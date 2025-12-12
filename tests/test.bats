#!/usr/bin/env bats

# Bats is a testing framework for Bash
# Documentation https://bats-core.readthedocs.io/en/stable/
# Bats libraries documentation https://github.com/ztombol/bats-docs

# For local tests, install bats-core, bats-assert, bats-file, bats-support
# And run this in the add-on root directory:
#   bats ./tests/test.bats
# To exclude release tests:
#   bats ./tests/test.bats --filter-tags '!release'
# For debugging:
#   bats ./tests/test.bats --show-output-of-passing-tests --verbose-run --print-output-on-failure

setup() {
  set -eu -o pipefail
  export GITHUB_REPO=Cambrico/ddev-ansible

  TEST_BREW_PREFIX="$(brew --prefix 2>/dev/null || true)"
  export BATS_LIB_PATH="${BATS_LIB_PATH}:${TEST_BREW_PREFIX}/lib:/usr/lib/bats"
  bats_load_library bats-assert
  bats_load_library bats-file
  bats_load_library bats-support

  DIR="$(cd "$(dirname "${BATS_TEST_FILENAME}")/.." >/dev/null 2>&1 && pwd)"
  export DIR
  PROJNAME="test-$(basename "${GITHUB_REPO}")"
  export PROJNAME
  mkdir -p "${HOME}/tmp"
  TESTDIR="$(mktemp -d "${HOME}/tmp/${PROJNAME}.XXXXXX")"
  export TESTDIR
  export DDEV_NONINTERACTIVE=true
  export DDEV_NO_INSTRUMENTATION=true
  ddev delete -Oy "${PROJNAME}" >/dev/null 2>&1 || true
  cd "${TESTDIR}"
  # The instance does not need webserver routing or database.
  run ddev config --project-name="${PROJNAME}" --project-tld=ddev.site \
    --webserver-type=generic \
    --omit-containers="db"
  assert_success
  run ddev start -y
  assert_success
}

health_checks() {
  local ANSIBLE_BIN_DIR="${1:-/usr/bin}"
  # Ensure the ansible commands are available
  run ddev ansible --version
  assert_success
  assert_output --partial "executable location = ${ANSIBLE_BIN_DIR}/ansible"

  run ddev ansible-community --version
  assert_success
  assert_output --partial "Ansible community version"

  run ddev ansible-config --version
  assert_success
  assert_output --partial "executable location = ${ANSIBLE_BIN_DIR}/ansible-config"

  run ddev ansible-connection --version
  assert_success
  assert_output --partial "executable location = ${ANSIBLE_BIN_DIR}/ansible-connection"

  run ddev ansible-console --version
  assert_success
  assert_output --partial "executable location = ${ANSIBLE_BIN_DIR}/ansible-console"

  run ddev ansible-doc --version
  assert_success
  assert_output --partial "executable location = ${ANSIBLE_BIN_DIR}/ansible-doc"

  run ddev ansible-galaxy --version
  assert_success
  assert_output --partial "executable location = ${ANSIBLE_BIN_DIR}/ansible-galaxy"

  run ddev ansible-inventory --version
  assert_success
  assert_output --partial "executable location = ${ANSIBLE_BIN_DIR}/ansible-inventory"

  run ddev ansible-playbook --version
  assert_success
  assert_output --partial "executable location = ${ANSIBLE_BIN_DIR}/ansible-playbook"

  run ddev ansible-pull --version
  assert_success
  assert_output --partial "executable location = ${ANSIBLE_BIN_DIR}/ansible-pull"

  run ddev ansible-test --version
  assert_success
  assert_output --partial "ansible-test version"

  run ddev ansible-vault --version
  assert_success
  assert_output --partial "executable location = ${ANSIBLE_BIN_DIR}/ansible-vault"
}

health_check_dist_files() {
  assert_exists .ddev/config.ansible.yaml
  assert_not_exists .ddev/.env.ddev-ansible
  assert_not_exists .ddev/docker-compose.ddev-ansible.yaml
  assert_not_exists web-build/Dockerfile.ddev-ansible
}

health_check_docker_files() {
  assert_not_exists .ddev/config.ansible.yaml
  assert_exists .ddev/.env.ddev-ansible
  assert_exists .ddev/docker-compose.ddev-ansible.yaml
  assert_exists .ddev/web-build/Dockerfile.ddev-ansible
}

teardown() {
  set -eu -o pipefail
  ddev delete -Oy "${PROJNAME}" >/dev/null 2>&1
  # Persist TESTDIR if running inside GitHub Actions. Useful for uploading test result artifacts
  # See example at https://github.com/ddev/github-action-add-on-test#preserving-artifacts
  if [ -n "${GITHUB_ENV:-}" ]; then
    [ -e "${GITHUB_ENV:-}" ] && echo "TESTDIR=${HOME}/tmp/${PROJNAME}" >> "${GITHUB_ENV}"
  else
    [ "${TESTDIR}" != "" ] && rm -rf "${TESTDIR}"
  fi
}

@test "install from directory" {
  set -eu -o pipefail
  echo "# ddev add-on get ${DIR} with project ${PROJNAME} in $(pwd)" >&3
  run ddev add-on get "${DIR}"
  assert_success
  # By default, it should install the dist version of ansible, so only certain files should exist.
  health_check_dist_files
  run ddev restart -y
  assert_success
  health_checks
}

# bats test_tags=release
@test "install from release" {
  set -eu -o pipefail
  echo "# ddev add-on get ${GITHUB_REPO} with project ${PROJNAME} in $(pwd)" >&3
  run ddev add-on get "${GITHUB_REPO}"
  assert_success
  # By default, it should install the dist version of ansible, so only certain files should exist.
  health_check_dist_files
  run ddev restart -y
  assert_success
  health_checks
}

@test "install with docker-compose" {
  set -eu -o pipefail
  cd "${TESTDIR}" || ( printf "unable to cd to %s\n" "${TESTDIR}" && exit 1 )

  # Use docker-based installation.
  run ddev dotenv set .ddev/.env.ddev-ansible --ansible-use-dist=false
  assert_success

  echo "# ddev add-on get ${DIR} with project ${PROJNAME} in ${TESTDIR} ($(pwd))" >&3
  run ddev add-on get "${DIR}"
  assert_success

  # Check that the required files for a docker build are present.
  health_check_docker_files

  run ddev restart -y
  assert_success

  # Ensure commands are still working as expected
  health_checks /opt/ansible-venv/bin
}

# bats test_tags=ansible_version
@test "verify installation of specific ansible version" {
  set -eu -o pipefail
  cd "${TESTDIR}" || ( printf "unable to cd to %s\n" "${TESTDIR}" && exit 1 )

  # Install ansible 2.20 and python 3.12
  echo "# setting ansible and python versions with project ${PROJNAME} in ${TESTDIR} ($(pwd))" >&3
  ANSIBLE_PYTHON_VERSION='3.12'
  ANSIBLE_CORE_VERSION='2.20'
  ANSIBLE_VERSION='13.0.0'
  ANSIBLE_LINT_VERSION='25.12.0'
  run ddev dotenv set .ddev/.env.ddev-ansible \
    --ansible-use-dist=false \
    --ansible-python-version="$ANSIBLE_PYTHON_VERSION" \
    --ansible-core-version="$ANSIBLE_CORE_VERSION" \
    --ansible-version="$ANSIBLE_VERSION" \
    --ansible-lint-version="$ANSIBLE_LINT_VERSION"
  assert_success

  echo "# ddev add-on get ${DIR} with project ${PROJNAME} in ${TESTDIR} ($(pwd))" >&3
  run ddev add-on get "${DIR}"
  assert_success

  # Check that the required files for a docker build are present.
  health_check_docker_files

  run ddev restart -y
  assert_success

  # Ensure the correct Python version is installed.
  run ddev exec "python --version"
  assert_success
  assert_output --partial "Python 3.12"

  run ddev ansible --version
  assert_success
  assert_output --partial "ansible [core 2.20.0]"

  run ddev ansible-community --version
  assert_success
  assert_output --partial "Ansible community version 13.0.0"

  run ddev ansible-lint --version --nocolor
  assert_success
  assert_output --partial "ansible-lint 25.12.0"

  # Ensure commands are still working as expected
  health_checks /opt/ansible-venv/bin
}
