use anyhow::Result;
use axum::{
    extract::{Path, State},
    http::StatusCode,
    response::IntoResponse,
    routing::{get, post},
    Json, Router,
};
use clap::Parser;
use serde::{Deserialize, Serialize};
use std::{
    collections::HashMap,
    path::PathBuf,
    sync::Arc,
};
use tokio::sync::RwLock;
use tower_http::trace::TraceLayer;
use tracing::{info, warn};
use uuid::Uuid;

#[derive(Parser)]
#[command(author, version, about = "Supervisor agent for Mac automation", long_about = None)]
struct Cli {
    #[arg(short, long, default_value = "0.0.0.0")]
    host: String,

    #[arg(short, long, default_value = "3000")]
    port: u16,

    #[arg(short, long, default_value = "/Users/yurikrupnik/agent-system/agents")]
    agents_dir: PathBuf,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
enum AgentStatus {
    Idle,
    Running,
    Completed,
    Failed,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
enum AgentType {
    Dotfile,
    Cluster,
    Security,
    Dev,
    Gitops,
    RustExpert,
    K8sExpert,
    SecurityExpert,
    IacExpert,
    DocsExpert,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
struct AgentConfig {
    name: String,
    agent_type: AgentType,
    description: String,
    max_parallel_tasks: usize,
    memory_limit_mb: usize,
    specialization_prompt: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
struct Agent {
    id: Uuid,
    config: AgentConfig,
    status: AgentStatus,
    current_task: Option<Task>,
    created_at: chrono::DateTime<chrono::Utc>,
    updated_at: chrono::DateTime<chrono::Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
struct Task {
    id: Uuid,
    description: String,
    priority: u8,
    created_at: chrono::DateTime<chrono::Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
struct CreateAgentRequest {
    config: AgentConfig,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
struct AssignTaskRequest {
    description: String,
    priority: u8,
}

type SharedState = Arc<RwLock<AppState>>;

struct AppState {
    agents: HashMap<Uuid, Agent>,
    task_queue: Vec<Task>,
}

impl AppState {
    fn new() -> Self {
        Self {
            agents: HashMap::new(),
            task_queue: Vec::new(),
        }
    }
}

#[tokio::main]
async fn main() -> Result<()> {
    tracing_subscriber::fmt()
        .with_env_filter(
            tracing_subscriber::EnvFilter::try_from_default_env()
                .unwrap_or_else(|_| "agent_system=info,tower_http=debug".into()),
        )
        .json()
        .init();

    let cli = Cli::parse();
    let addr = format!("{}:{}", cli.host, cli.port);

    let state = Arc::new(RwLock::new(AppState::new()));

    let app = Router::new()
        .route("/", get(root))
        .route("/health", get(health))
        .route("/agents", get(list_agents).post(create_agent))
        .route("/agents/:id", get(get_agent).delete(delete_agent))
        .route("/agents/:id/task", post(assign_task))
        .route("/tasks", get(list_tasks).post(create_task))
        .layer(TraceLayer::new_for_http())
        .with_state(state);

    info!("Starting supervisor agent on {}", addr);

    let listener = tokio::net::TcpListener::bind(&addr).await?;
    axum::serve(listener, app).await?;

    Ok(())
}

async fn root() -> &'static str {
    "Agent System Supervisor v0.1.0"
}

async fn health() -> StatusCode {
    StatusCode::OK
}

async fn list_agents(State(state): State<SharedState>) -> impl IntoResponse {
    let state = state.read().await;
    let agents: Vec<&Agent> = state.agents.values().collect();
    Json(agents)
}

async fn create_agent(
    State(state): State<SharedState>,
    Json(req): Json<CreateAgentRequest>,
) -> impl IntoResponse {
    let mut state = state.write().await;

    let now = chrono::Utc::now();
    let agent = Agent {
        id: Uuid::new_v4(),
        config: req.config,
        status: AgentStatus::Idle,
        current_task: None,
        created_at: now,
        updated_at: now,
    };

    info!("Created agent: {} ({})", agent.config.name, agent.id);
    let id = agent.id;
    state.agents.insert(id, agent.clone());

    (StatusCode::CREATED, Json(agent))
}

async fn get_agent(
    State(state): State<SharedState>,
    Path(id): Path<Uuid>,
) -> impl IntoResponse {
    let state = state.read().await;

    match state.agents.get(&id) {
        Some(agent) => Ok(Json(agent.clone())),
        None => {
            warn!("Agent not found: {}", id);
            Err(StatusCode::NOT_FOUND)
        }
    }
}

async fn delete_agent(
    State(state): State<SharedState>,
    Path(id): Path<Uuid>,
) -> impl IntoResponse {
    let mut state = state.write().await;

    match state.agents.remove(&id) {
        Some(_) => {
            info!("Deleted agent: {}", id);
            StatusCode::NO_CONTENT
        }
        None => {
            warn!("Agent not found for deletion: {}", id);
            StatusCode::NOT_FOUND
        }
    }
}

async fn assign_task(
    State(state): State<SharedState>,
    Path(id): Path<Uuid>,
    Json(req): Json<AssignTaskRequest>,
) -> impl IntoResponse {
    let mut state = state.write().await;

    match state.agents.get_mut(&id) {
        Some(agent) => {
            let task = Task {
                id: Uuid::new_v4(),
                description: req.description,
                priority: req.priority,
                created_at: chrono::Utc::now(),
            };

            agent.current_task = Some(task.clone());
            agent.status = AgentStatus::Running;
            agent.updated_at = chrono::Utc::now();

            info!("Assigned task {} to agent {}", task.id, id);
            Ok(Json(task))
        }
        None => {
            warn!("Agent not found for task assignment: {}", id);
            Err(StatusCode::NOT_FOUND)
        }
    }
}

async fn list_tasks(State(state): State<SharedState>) -> impl IntoResponse {
    let state = state.read().await;
    Json(&state.task_queue)
}

async fn create_task(
    State(state): State<SharedState>,
    Json(req): Json<AssignTaskRequest>,
) -> impl IntoResponse {
    let mut state = state.write().await;

    let task = Task {
        id: Uuid::new_v4(),
        description: req.description,
        priority: req.priority,
        created_at: chrono::Utc::now(),
    };

    state.task_queue.push(task.clone());
    state.task_queue.sort_by(|a, b| b.priority.cmp(&a.priority));

    info!("Created task: {} (priority: {})", task.id, task.priority);
    (StatusCode::CREATED, Json(task))
}
