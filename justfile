set shell := ["nu", "-c"]

supervisor-start *args='':
    nu scripts/nu/index.nu supervisor start {{args}}

supervisor-health:
    nu scripts/nu/index.nu supervisor health

agent-list:
    nu scripts/nu/index.nu agent list

agent-create name type='dev':
    nu scripts/nu/index.nu agent create {{name}} --type {{type}}

task-list:
    nu scripts/nu/index.nu task list

mac-setup:
    nu scripts/nu/index.nu mac setup

test:
    cargo test --all

build:
    cargo build --release

clean:
    cargo clean

fmt:
    cargo fmt

clippy:
    cargo clippy -- -D warnings

check: fmt clippy test
