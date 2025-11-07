#!/usr/bin/env nu

export const AGENT_TYPES = {
  dotfile: "dotfile",
  cluster: "cluster",
  security: "security",
  dev: "dev",
  gitops: "gitops",
  rust_expert: "rustexpert",
  k8s_expert: "k8sexpert",
  security_expert: "securityexpert",
  iac_expert: "iacexpert",
  docs_expert: "docsexpert",
}

export def log [level: string, msg: string] {
  let ts = (date now | format date "%d-%m-%Y %H:%M:%S")
  let color = match $level {
      "info"  => "cyan_bold"
      "warning"  => "yellow_bold"
      "error" => "red_bold"
      "critical" => "blue_bold"
      "success" => "green_bold"
      "trace" => "purple_bold"
      "debug" => "blue_bold"
      _       => "white"
  }
  print $"(ansi $color)[($ts)][($level)] ($msg)(ansi reset)"
}

export def command-exists [command: string] {
    (which $command | is-not-empty)
}

export def _require-bin [name: string] {
  if (which $name | is-empty) {
    error make { msg: $"Required binary not found on PATH: ($name)" }
  }
}

export def _tmpfile [stem:string] {
  let dir = $env.TMPDIR? | default "/tmp"
  let ts  = (date now | format date "%Y%m%d%H%M%S")
  $"($dir)/($stem)-($ts)-($env.USER).tmp"
}
