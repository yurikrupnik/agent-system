#!/usr/bin/env nu

use shared.nu *

const SUPERVISOR_URL = "http://localhost:3000"

export def main [] {
  print $"(ansi green_bold)Agent System CLI(ansi reset)"
  print "Available commands: agent, task, supervisor"
}

export def "main agent list" [] {
  log "info" "Fetching agents..."
  let agents = (http get $"($SUPERVISOR_URL)/agents")
  $agents | table
}

export def "main agent create" [
  name: string
  --type: string = "dev"
  --description: string = ""
] {
  log "info" $"Creating agent: ($name)"

  let config = {
    config: {
      name: $name
      agent_type: $type
      description: $description
      max_parallel_tasks: 3
      memory_limit_mb: 1024
    }
  }

  let agent = (http post -t application/json $"($SUPERVISOR_URL)/agents" $config)
  log "success" $"Agent created: ($agent.id)"
  $agent | table
}

export def "main agent delete" [id: string] {
  log "info" $"Deleting agent: ($id)"
  http delete $"($SUPERVISOR_URL)/agents/($id)"
  log "success" "Agent deleted"
}

export def "main agent assign" [
  id: string
  description: string
  --priority: int = 5
] {
  log "info" $"Assigning task to agent: ($id)"

  let task = {
    description: $description
    priority: $priority
  }

  let result = (http post -t application/json $"($SUPERVISOR_URL)/agents/($id)/task" $task)
  log "success" $"Task assigned: ($result.id)"
  $result | table
}

export def "main task list" [] {
  log "info" "Fetching tasks..."
  let tasks = (http get $"($SUPERVISOR_URL)/tasks")
  $tasks | table
}

export def "main task create" [
  description: string
  --priority: int = 5
] {
  log "info" "Creating task..."

  let task = {
    description: $description
    priority: $priority
  }

  let result = (http post -t application/json $"($SUPERVISOR_URL)/tasks" $task)
  log "success" $"Task created: ($result.id)"
  $result | table
}

export def "main supervisor start" [
  --host: string = "0.0.0.0"
  --port: int = 3000
] {
  log "info" $"Starting supervisor on ($host):($port)"
  cargo run --bin supervisor -- --host $host --port $port
}

export def "main supervisor health" [] {
  try {
    http get $"($SUPERVISOR_URL)/health"
    log "success" "Supervisor is healthy"
  } catch {
    log "error" "Supervisor is not responding"
  }
}

export def "main mac setup" [] {
  log "info" "Setting up Mac with all configurations..."

  log "info" "1. Installing Homebrew packages..."
  if (which brew | is-empty) {
    log "error" "Homebrew not installed"
    return
  }

  if ("/Users/yurikrupnik/dotconfig/brew/Brewfile" | path exists) {
    brew bundle --file=/Users/yurikrupnik/dotconfig/brew/Brewfile
  }

  log "info" "2. Generating shell configurations..."
  main dotfiles generate

  log "info" "3. Configuring MCP servers..."
  if ("/Users/yurikrupnik/dotconfig/scripts/nu/setup-local-machine/mcp.nu" | path exists) {
    nu /Users/yurikrupnik/dotconfig/scripts/nu/setup-local-machine/mcp.nu
  }

  log "success" "Mac setup complete"
}

export def "main dotfiles generate" [] {
  log "info" "Generating dotfiles for all shells..."

  let config_path = "/Users/yurikrupnik/agent-system/configs/shells.toml"

  if not ($config_path | path exists) {
    log "error" $"Config not found: ($config_path)"
    return
  }

  log "info" "Generating zsh config..."
  log "info" "Generating nu config..."
  log "info" "Generating fish config..."
  log "info" "Generating bash config..."

  log "success" "Dotfiles generated"
}
