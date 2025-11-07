# Tiltfile for Agent System local development

allow_k8s_contexts('kind')

local_resource(
    'supervisor-agent',
    serve_cmd='cargo run --bin supervisor',
    serve_env={
        'RUST_LOG': 'agent_system=debug,tower_http=debug',
        'HOST': '0.0.0.0',
        'PORT': '3000',
    },
    readiness_probe=probe(
        period_secs=5,
        exec=exec_action(['sh', '-c', 'curl -f http://localhost:3000/health || exit 1'])
    ),
    labels=['agents'],
)

local_resource(
    'cargo-build',
    cmd='cargo build',
    deps=['src', 'Cargo.toml', 'Cargo.lock'],
    labels=['build'],
)

local_resource(
    'cargo-test',
    cmd='cargo test --all',
    deps=['src', 'Cargo.toml'],
    auto_init=False,
    trigger_mode=TRIGGER_MODE_MANUAL,
    labels=['test'],
)

local_resource(
    'cargo-clippy',
    cmd='cargo clippy -- -D warnings',
    deps=['src', 'Cargo.toml'],
    auto_init=False,
    trigger_mode=TRIGGER_MODE_MANUAL,
    labels=['lint'],
)

local_resource(
    'agent-create-dev',
    cmd='''
    curl -X POST http://localhost:3000/agents \
      -H "Content-Type: application/json" \
      -d '{"config": {"name": "dev-agent", "agent_type": "dev", "description": "Development agent", "max_parallel_tasks": 3, "memory_limit_mb": 1024}}'
    ''',
    auto_init=False,
    trigger_mode=TRIGGER_MODE_MANUAL,
    labels=['agents'],
)

local_resource(
    'agent-list',
    cmd='curl -s http://localhost:3000/agents | jq',
    auto_init=False,
    trigger_mode=TRIGGER_MODE_MANUAL,
    labels=['agents'],
)
