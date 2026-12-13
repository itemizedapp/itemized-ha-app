# release-automation Specification

## Purpose


Defines the CI and release automation that validates the App repository and publishes a multi-arch wrapper image in lockstep with upstream itemized releases.

## Requirements


### Requirement: Pull request and push validation
The repository SHALL run lint checks on pushes and pull requests that validate repository and App YAML, ShellCheck the launcher and release metadata scripts, Hadolint the Dockerfile, run launcher and metadata script tests, and lint the App with the Home Assistant add-on linter.

#### Scenario: Invalid YAML is rejected
- **WHEN** a pull request changes `repository.yaml`, `config.yaml`, `build.yaml`, or a translation file into invalid YAML
- **THEN** the lint workflow fails and blocks merging

#### Scenario: Launcher defect is rejected
- **WHEN** a pull request changes the launcher and it fails ShellCheck or the launcher test suite
- **THEN** the lint workflow fails

#### Scenario: Invalid App definition is rejected
- **WHEN** a pull request makes the App definition fail the Home Assistant add-on linter
- **THEN** the lint workflow fails

### Requirement: Release trigger contract
The release workflow SHALL be triggerable by a `repository_dispatch` event of type `itemized-release` carrying a `version` payload and by a manual `workflow_dispatch` with a `version` input.

#### Scenario: Upstream release dispatches the workflow
- **WHEN** the `itemized` repository sends `repository_dispatch` with type `itemized-release` and `client_payload.version` set to `1.6.0`
- **THEN** the release workflow runs for version `1.6.0`

#### Scenario: Maintainer triggers a release manually
- **WHEN** a maintainer runs the workflow manually with version `1.6.0`
- **THEN** the release workflow runs for version `1.6.0`

### Requirement: Version and upstream image verification
The release workflow SHALL reject any version that is not SemVer and SHALL verify that the matching upstream `ghcr.io/itemizedapp/itemized:<version>` multi-arch image exists before building anything.

#### Scenario: Invalid version input
- **WHEN** the supplied version is empty, malformed, or not SemVer
- **THEN** the workflow fails before building or changing files

#### Scenario: Missing upstream image
- **WHEN** the supplied version has no published `ghcr.io/itemizedapp/itemized:<version>` image
- **THEN** the workflow fails before building or changing files

#### Scenario: Valid upstream release
- **WHEN** the supplied version is valid and the upstream image exists
- **THEN** the workflow proceeds to build the wrapper image

### Requirement: Publish image before metadata bump
The release workflow SHALL build and push the multi-arch wrapper image `ghcr.io/itemizedapp/itemized-ha-app` for `linux/amd64` and `linux/arm64` with both the version and `latest` tags before updating the App version in `config.yaml`.

#### Scenario: Successful publication
- **WHEN** the image build and push succeed
- **THEN** both architecture manifests are available under the version tag and `latest`, and only then does the workflow update the App metadata

#### Scenario: Publication failure leaves metadata unchanged
- **WHEN** the image build or push fails
- **THEN** `config.yaml`, `build.yaml`, and the changelog remain at the previous version

#### Scenario: Supervisor never sees an unpublished version
- **WHEN** Home Assistant checks for App updates
- **THEN** any version visible in `config.yaml` already has a matching published wrapper image

### Requirement: Release metadata synchronization
After a successful image push, the release workflow SHALL set the `version` in the App definition, update every `build.yaml` base image reference and the `Dockerfile` default `BUILD_FROM` argument to the same upstream version, and prepend a release entry to the App changelog populated with the upstream GitHub Release summary and `### Upgrade notes` when available (falling back to a minimal wrapper-rebuild entry when upstream notes are unavailable).

#### Scenario: Metadata reflects the release
- **WHEN** the release workflow finishes successfully
- **THEN** `itemized/config.yaml` contains the new version, both `build.yaml` architectures and `itemized/Dockerfile` default `ARG BUILD_FROM` reference `ghcr.io/itemizedapp/itemized:<version>`, and `itemized/CHANGELOG.md` has a new top entry

#### Scenario: Upstream notes populate App changelog
- **WHEN** upstream GitHub Release notes for `v<version>` are available with a summary and `### Upgrade notes`
- **THEN** `itemized/CHANGELOG.md` includes the upstream summary, `### Upgrade notes`, and an upstream release link

#### Scenario: Missing upstream notes fall back cleanly
- **WHEN** upstream GitHub Release notes are unavailable or empty
- **THEN** `itemized/CHANGELOG.md` falls back to the minimal wrapper-rebuild entry without failing the release

#### Scenario: Wrapper image tag matches the App version
- **WHEN** a user installs or updates the App at version `1.6.0`
- **THEN** the wrapper image tag pulled is `1.6.0`

### Requirement: Reviewable release pull request
The default release path SHALL open a pull request containing the metadata, Dockerfile default, and changelog changes rather than committing directly to the default branch, and the required token permissions SHALL be documented.

#### Scenario: Release PR is opened
- **WHEN** the wrapper image push succeeds
- **THEN** the workflow opens a pull request against the default branch with the version, build, Dockerfile default, and changelog updates

#### Scenario: Maintainer reviews before users update
- **WHEN** the release pull request is open but not merged
- **THEN** Home Assistant users continue to see the previously published App version

### Requirement: Upstream dispatch documentation
The repository documentation SHALL show the exact step `itemized` needs to trigger this repository's release workflow and which token permission that step requires.

#### Scenario: Maintainer wires up upstream releases
- **WHEN** a maintainer reads the release documentation
- **THEN** they can copy a `repository_dispatch` step using event type `itemized-release` and the target repository, plus the required token scope
