#!/usr/bin/env nu

use shared.nu *

const CONFIG_PATH = "/Users/yurikrupnik/agent-system/configs/shells.toml"

def load_config [] {
    if not ($CONFIG_PATH | path exists) {
        error make { msg: $"Config file not found: ($CONFIG_PATH)" }
    }
    open $CONFIG_PATH | from toml
}

export def "main generate" [
    --all(-a)
    --zsh(-z)
    --nu(-n)
    --fish(-f)
    --bash(-b)
] {
    let config = (load_config)

    if $all or $zsh {
        log "info" "Generating zsh configuration..."
        generate_zsh $config
    }

    if $all or $nu {
        log "info" "Generating nushell configuration..."
        generate_nu $config
    }

    if $all or $fish {
        log "info" "Generating fish configuration..."
        generate_fish $config
    }

    if $all or $bash {
        log "info" "Generating bash configuration..."
        generate_bash $config
    }

    if not ($all or $zsh or $nu or $fish or $bash) {
        log "warning" "No shell specified, use --all or --zsh/--nu/--fish/--bash"
    }
}

def generate_zsh [config: record] {
    let output_path = $"($env.HOME)/.zshrc.generated"
    log "info" $"Writing to: ($output_path)"

    let env_vars = ($config.env | transpose key value | each {|it|
        $"export ($it.key)=($it.value)"
    } | str join "\n")

    let paths = ($config.paths.custom_paths | each {|p|
        $"export PATH=\"($p):$PATH\""
    } | str join "\n")

    let general_aliases = ($config.aliases.general | transpose key value | each {|it|
        $"alias ($it.key)='($it.value)'"
    } | str join "\n")

    let zsh_aliases = if "zsh_specific" in $config.aliases {
        $config.aliases.zsh_specific | transpose key value | each {|it|
            $"alias ($it.key)='($it.value)'"
        } | str join "\n"
    } else {
        ""
    }

    let content = $"# Generated zsh configuration
# Generated: (date now | format date '%Y-%m-%d %H:%M:%S')
# Source: ($CONFIG_PATH)

# Environment Variables
($env_vars)

# PATH Configuration
($paths)

# General Aliases
($general_aliases)

# Zsh-specific Aliases
($zsh_aliases)

# Starship prompt
if command -v starship &> /dev/null; then
    eval \"$(starship init zsh)\"
fi

# Zoxide
if command -v zoxide &> /dev/null; then
    eval \"$(zoxide init zsh)\"
fi

# FZF
if command -v fzf &> /dev/null; then
    source <(fzf --zsh)
fi

# Completions
if command -v kubectl &> /dev/null; then
    source <(kubectl completion zsh)
fi
"

    $content | save -f $output_path
    log "success" $"Zsh config generated: ($output_path)"
}

def generate_nu [config: record] {
    let output_path = $"($env.HOME)/.config/nushell/env.nu.generated"
    log "info" $"Writing to: ($output_path)"

    let env_vars = ($config.env | transpose key value | each {|it|
        $"$env.($it.key) = \"($it.value)\""
    } | str join "\n")

    let paths = ($config.paths.custom_paths | each {|p| $"\"($p)\""} | str join ", ")

    let content = $"# Generated nushell configuration
# Generated: (date now | format date '%Y-%m-%d %H:%M:%S')
# Source: ($CONFIG_PATH)

# Environment Variables
($env_vars)

# PATH Configuration
$env.PATH = ($env.PATH | split row (char esep) | prepend [($paths)])

# Starship
if (which starship | is-not-empty) {
    mkdir ~/.cache/starship
    starship init nu | save -f ~/.cache/starship/init.nu
}

# Zoxide
if (which zoxide | is-not-empty) {
    zoxide init nushell | save -f ~/.zoxide.nu
}
"

    $content | save -f $output_path
    log "success" $"Nu config generated: ($output_path)"

    let config_path = $"($env.HOME)/.config/nushell/config.nu.generated"
    let general_aliases = ($config.aliases.general | transpose key value | each {|it|
        $"alias ($it.key) = ($it.value)"
    } | str join "\n")

    let nu_aliases = if "nu_specific" in $config.aliases {
        $config.aliases.nu_specific | transpose key value | each {|it|
            $"alias ($it.key) = ($it.value)"
        } | str join "\n"
    } else {
        ""
    }

    let config_content = $"# Generated nushell config
# Generated: (date now | format date '%Y-%m-%d %H:%M:%S')

# General Aliases
($general_aliases)

# Nu-specific Aliases
($nu_aliases)
"

    $config_content | save -f $config_path
    log "success" $"Nu config.nu generated: ($config_path)"
}

def generate_fish [config: record] {
    let output_path = $"($env.HOME)/.config/fish/config.fish.generated"
    log "info" $"Writing to: ($output_path)"

    let env_vars = ($config.env | transpose key value | each {|it|
        $"set -gx ($it.key) ($it.value)"
    } | str join "\n")

    let paths = ($config.paths.custom_paths | each {|p|
        $"set -gx PATH ($p) $PATH"
    } | str join "\n")

    let general_aliases = ($config.aliases.general | transpose key value | each {|it|
        $"alias ($it.key)='($it.value)'"
    } | str join "\n")

    let fish_aliases = if "fish_specific" in $config.aliases {
        $config.aliases.fish_specific | transpose key value | each {|it|
            $"alias ($it.key)='($it.value)'"
        } | str join "\n"
    } else {
        ""
    }

    let content = $"# Generated fish configuration
# Generated: (date now | format date '%Y-%m-%d %H:%M:%S')
# Source: ($CONFIG_PATH)

# Environment Variables
($env_vars)

# PATH Configuration
($paths)

# General Aliases
($general_aliases)

# Fish-specific Aliases
($fish_aliases)

# Starship prompt
if command -v starship &> /dev/null
    starship init fish | source
end

# Zoxide
if command -v zoxide &> /dev/null
    zoxide init fish | source
end
"

    $content | save -f $output_path
    log "success" $"Fish config generated: ($output_path)"
}

def generate_bash [config: record] {
    let output_path = $"($env.HOME)/.bashrc.generated"
    log "info" $"Writing to: ($output_path)"

    let env_vars = ($config.env | transpose key value | each {|it|
        $"export ($it.key)=($it.value)"
    } | str join "\n")

    let paths = ($config.paths.custom_paths | each {|p|
        $"export PATH=\"($p):$PATH\""
    } | str join "\n")

    let general_aliases = ($config.aliases.general | transpose key value | each {|it|
        $"alias ($it.key)='($it.value)'"
    } | str join "\n")

    let bash_aliases = if "bash_specific" in $config.aliases {
        $config.aliases.bash_specific | transpose key value | each {|it|
            $"alias ($it.key)='($it.value)'"
        } | str join "\n"
    } else {
        ""
    }

    let content = $"# Generated bash configuration
# Generated: (date now | format date '%Y-%m-%d %H:%M:%S')
# Source: ($CONFIG_PATH)

# Environment Variables
($env_vars)

# PATH Configuration
($paths)

# General Aliases
($general_aliases)

# Bash-specific Aliases
($bash_aliases)

# Starship prompt
if command -v starship &> /dev/null; then
    eval \"$(starship init bash)\"
fi

# Zoxide
if command -v zoxide &> /dev/null; then
    eval \"$(zoxide init bash)\"
fi
"

    $content | save -f $output_path
    log "success" $"Bash config generated: ($output_path)"
}

export def main [] {
    print "Shell configuration generator"
    print "Usage: nu shell-gen.nu generate [--all|--zsh|--nu|--fish|--bash]"
}
