[![add-on registry](https://img.shields.io/badge/DDEV-Add--on_Registry-blue)](https://addons.ddev.com)
[![tests](https://github.com/cambrico/ddev-ansible/actions/workflows/tests.yml/badge.svg?branch=main)](https://github.com/cambrico/ddev-ansible/actions/workflows/tests.yml?query=branch%3Amain)
[![last commit](https://img.shields.io/github/last-commit/cambrico/ddev-ansible)](https://github.com/cambrico/ddev-ansible/commits)
[![release](https://img.shields.io/github/v/release/cambrico/ddev-ansible)](https://github.com/cambrico/ddev-ansible/releases/latest)

# DDEV Ansible

## Overview

This add-on integrates Ansible into your [DDEV](https://ddev.com/) project.

## Installation

```bash
ddev add-on get cambrico/ddev-ansible
ddev restart
```

After installation, make sure to commit the `.ddev` directory to version control.

### Dependencies
Make sure you have [DDEV v1.25.1+ installed](https://ddev.readthedocs.io/en/latest/users/install/ddev-installation/)

## Commands

The following commands are available:

| Command              | Usage                               |
|----------------------|-------------------------------------|
| `ansible`            | `ddev ansible [options]`            |
| `ansible-community`  | `ddev ansible-community [options]`  |
| `ansible-config`     | `ddev ansible-config [options]`     |
| `ansible-connection` | `ddev ansible-connection [options]` |
| `ansible-console`    | `ddev ansible-console [options]`    |
| `ansible-doc`        | `ddev ansible-doc [options]`        |
| `ansible-galaxy`     | `ddev ansible-galaxy [options]`     |
| `ansible-inventory`  | `ddev ansible-inventory [options]`  |
| `ansible-lint`       | `ddev ansible-lint [options]`       |
| `ansible-playbook`   | `ddev ansible-playbook [options]`   |
| `ansible-pull`       | `ddev ansible-pull [options]`       |
| `ansible-test`       | `ddev ansible-test [options]`       |
| `ansible-vault`      | `ddev ansible-vault [options]`      |

## Advanced Customization

In order to use a specific version of ansible, the `ANSIBLE_USE_DIST` environment variable must be `false`:

```bash
# Disable using the default ansible package distributed with the image.
ddev dotenv set .ddev/.env.ddev-ansible --ansible-use-dist=false
# Specify the default version of ansible to use (optional, will use the add-on defaults if omitted).
ddev dotenv set .ddev/.env.ddev-ansible \
  --ansible-core-version=2.14.18 \
  --ansible-version=7.7.0 \
  --ansible-core-version=6.13.1
# Fetch the ansible add-on.
ddev add-on get cambrico/ddev-ansible
ddev restart
```

Please note that setting `ANSIBLE_USE_DIST` to `false` will result in slower build times.

Make sure to commit the `.ddev/.env.ddev-ansible` file to version control. And if using a custom version, the
`#ddev-generated` line should not be present to ensure that future updates to the add-on won't delete your changes.

### Mitogen

When `ANSIBLE_USE_DIST` is `false`, the latest version of [Mitogen](https://mitogen.networkgenomics.com/ansible_detailed.html)
will be automatically installed as part of the build and available for use.

Then update your `ansible.cfg` file to use it:

```ini
[defaults]
strategy = mitogen_linear
```

If using the distributed version of Ansible, then you may install Mitogen using the [serverscom.mitogen](https://galaxy.ansible.com/ui/repo/published/serverscom/mitogen/)
Ansible galaxy collection, or with `pip3 install mitogen`, and it should automatically be available as a strategy.

Mitogen can be exponentially faster than the default Ansible strategy, so it's highly recommended to use it where possible.

### Customization options

All customization options:

| Variable                   | Flag                         | Default                 |
|----------------------------|------------------------------|-------------------------|
| `ANSIBLE_CORE_VERSION`     | `--ansible-core-version`     | `2.19.4`                |
| `ANSIBLE_VERSION`          | `--ansible-version`          | `12.2.0`                |
| `ANSIBLE_LINT_VERSION`     | `--ansible-lint-version`     | `25.9.0`                |
| `ANSIBLE_USE_DIST`         | `--ansible-use-dist`         | `true` (`true`/`false`) |

## Contribution

There's a test suite in [test.bats](tests/test.bats) that makes sure the add-on continues to work as expected.
  * Bats is a testing framework that just uses Bash. To run a Bats test locally, you have to install [bats-core](https://bats-core.readthedocs.io/en/stable/installation.html) and its [libraries](https://github.com/ztombol/bats-docs) first (at least `bats-assert` and `bats-support`).
  * Then finally run `bats ./tests/test.bats` within the root of the addon.
  * To learn more about Bats see the [documentation](https://bats-core.readthedocs.io/en/stable/).

## Credits

**Contributed and maintained by [@cambrico](https://github.com/cambrico)**
