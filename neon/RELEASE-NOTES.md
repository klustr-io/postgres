# PostGIS in the default source build

Every compute image now packages PostGIS 3.6.4 and topology, compiled against
this checkout's PostgreSQL 18 headers from a SHA-256-pinned upstream archive.
`pg_available_extensions` advertises `postgis` without startup preloading;
administrators enable it per database with `CREATE EXTENSION postgis`.
The runtime includes GEOS and PROJ's coordinate-system database,
GeoJSON parsing and protobuf vector-tile support. Raster, SFCGAL and the
address standardizer are excluded. Licenses and dependency records remain in
the image's extension SBOM and file/package inventory.

PROJ 9.9.0 and SQLite 3.54.1 are SHA-256-pinned native builds. Optional PROJ
network and TIFF-grid support are disabled to avoid the distribution library's
older networking/image dependency chain. PostGIS also uses the pinned XML
headers/runtime, and Zstandard is updated to 1.6.0 for CVE-2026-124851. Native
libraries retain their own SBOM entries and licenses; publication keeps the
existing critical/high vulnerability gate.

The default image gate checks availability, installation, topology, geometry
intersection, geography distance, GeoJSON, coordinate transformation, actual
GiST index use, vector tiles and spatial readback after restart. Publication
still requires the existing PostgreSQL, DOCB, OAuth and security gates.
Existing deployments need the new coordinated images; older image tags and
the historical release records below do not acquire PostGIS retroactively.

# DOCB 0.2 JSONB storage and recovery repair - published candidate

Published on 6 November 2026 from `16c31bf0ccbc46870e93b2949d94af037231fd1e` in [GitHub run 42215882461](https://github.com/klustr-io/postgres/actions/runs/42215882461). All seven Linux AMD64 images use `sha-16c31bf0ccbc46870e93b2949d94af037231fd1e`. Independent anonymous manifest/config checks matched every digest, source label, platform and non-root user to the checksum-verified publication receipt.

Native OAuth/JWT/opaque introspection, secret rotation, packaged extensions and idle-safe statement telemetry passed. The image gate ran PostgreSQL regressions, the focused DOCB migration checks and three recovery-protocol tests. All seven security scans passed with zero critical/high matches; medium, low and unknown findings remain. See the [complete scan reports and manifest](https://github.com/klustr-io/postgres/actions/runs/42215882461/artifacts/13502569166). The vulnerability database was updated at `2026-11-06T09:50:00.021603275Z`.

| Component | Digest-pinned image |
| --- | --- |
| compute | `ghcr.io/klustr-io/neon-compute@sha256:fe37ae40fbfe2ce6af1f79d14444ccf7b7ebac3284bfd462467667c281dc334b` |
| pageserver | `ghcr.io/klustr-io/neon-pageserver@sha256:b650eb21228ea9788ec020288bbaf6f0b87e222e621c10a7b3fb923a6d901922` |
| safekeeper | `ghcr.io/klustr-io/neon-safekeeper@sha256:6e0b0e6c85b1f6bdcc29b376a4068897042f30995f3e3537af8ff3f961946d82` |
| storage-controller | `ghcr.io/klustr-io/neon-storage-controller@sha256:4547f6a6df45db282d8c04a6945953ced21e108130a8d6bf153f98f1f0d0b592` |
| storage-broker | `ghcr.io/klustr-io/neon-storage-broker@sha256:29572dc7b069d444fa5a68b95b7163118cb2ca7a99155ba2df6fb55beb8e8a5b` |
| proxy | `ghcr.io/klustr-io/neon-proxy@sha256:09af04f39c6c44f33a14a6f60af539f92a3d6e854507670452f67491e457d257` |
| tenant-controller | `ghcr.io/klustr-io/neon-tenant-controller@sha256:a0b292d1dc2d59a339a98011572cb8f7ac6c0558467fa7974ad6ac2ead4688cf` |

Use this coordinated set for the combined DOCB, WAL/durability, identity, extension, security and recovery changes. Branch publication leaves named release channels unchanged. The release remains experimental with `production_qualified: false`; deployment restore and public-app availability require separate verification after upgrading. Earlier entries below retain their historical source/publication context.

Includes the WAL receiver recovery repair: IDENTIFY_SYSTEM accepts row metadata
before its data row and rejects missing, duplicate, malformed-width or invalid-LSN
rows. Compute timeline and lease readers also skip metadata instead of treating
message zero as data. Three wire-protocol tests cover valid metadata/data,
metadata without a row and an invalid WAL frontier, and run in the image gate.
The previous client upgrade exposed this availability regression; a successful
build alone does not prove that an affected deployment has restored or recovered.

DOCB 0.2 makes DOCB storage the default behind the existing JSONB SQL type.
`docb.jsonb_storage` selects the connection/database default; a table's
`jsonb_storage` option overrides it. Existing JSONB operators, subscripts, GIN
indexes, views and driver type identity remain intact. Reading stored deltas
does not depend on the current write setting.
New inserts establish full bases and eligible updates use deltas; existing rows
are not rewritten on reads. Standard JSONB storage remains an explicit opt-out.
EXPLAIN VERBOSE reports standard-storage opt-outs with a migration hint, without
inspecting physical rows or claiming that migration is complete.

`CALL docb_migrate_table(relation, 'docb' | 'jsonb')` rewrites a table and its
existing descendants under an exclusive maintenance lock. Returning to JSONB
replaces the heap/TOAST storage, including obsolete delta versions. Both the
rewrite and policy change are transactional. `docb_migrate_database` changes
the database default, commits each supported physical relation separately and
accepts an explicit resume-after relation. Commands retain caller ownership
checks and do not use SECURITY DEFINER. They require rewrite disk/WAL headroom.

The legacy DOCB type remains available. Logical slots still select full-value
writes. Historical branches/backups retain their original format, and a reverse
migration is not a stock-PostgreSQL physical downgrade certification. The
coordinated candidate above includes this storage support; the earlier November 5
security image tag does not include DOCB 0.2. Existing performance figures are unchanged.
Benchmark controls explicitly select standard JSONB so the new default does not
silently change the meaning of their native/document/quorum comparisons.
Validation: the engine and extension compiled; ten focused checks passed for
default activation without an extension, EXPLAIN policy hints, JSONB compatibility,
ownership, rollback, partition/domain/materialized-view migration, resume and
immediate restart. Both existing JSONB regression groups passed under the new
default. The image build now runs the focused migration check after the standard
PostgreSQL regressions. These local checks used a disposable tmpfs fixture; no
production, S3, multi-zone or new performance qualification is claimed.
The pinned zlib archive now uses its versioned official GitHub release asset;
the old current-release URL returned 404. Source version, bytes and SHA-256 are
unchanged and the replacement download was independently hash-verified.
SDK package acquisition retains the same dated, signed Debian indexes but
prefetches exact package files from Debian's CDN, verifying size and SHA-256
before offline APT installation. This avoids snapshot pool HTTP 504 stalls.
Real package installation and rejection of correct-size corrupted bytes passed.
Slim controller builds without curl use APT's built-in HTTPS downloader with the
same authenticated SHA-256, size check and offline installation. Installing the
pinned OpenSSL packages in the exact curl-free Node base passed locally.
See [SQL migration and limitations](../DEPLOY.md#jsonb-storage-switching-and-sql-migration-experimental-source-candidate).

# Security hardening, candidate build 7bb4ca0

Bounds unauthenticated storage-protocol frames, rejects truncated Describe/Close
messages, removes credential payloads from authentication errors, and gives native
WAL feedback and cleanup a write deadline. Both PostgreSQL clients validate row
field counts. The checked-in normal client retains Neon replication APIs on
upstream 0.7.18.

Updates the AWS SDK, TLS, JWT, RSA and database adapter dependencies and pins Rust
1.99.1. S3-compatible endpoints retain the HTTP/1.1 streaming transport option.
The packaged psql omits Readline line editing/history to remove its ncurses dependency.
Both OCI publication workflows scan built archives before pushing them.
Storage TLS listeners explicitly select the certificate loader's crypto provider,
with a regression test covering both compiled Rustls backends.

The source dependency scan reports no critical/high findings. Two medium findings
remain. The [security review](docs/neon-production/architecture/SecurityReview.md)
records their exposure, verification scope and limitations. All seven AMD64 images
were built, scanned and published in
[GitHub run 41985026493](https://github.com/klustr-io/postgres/actions/runs/41985026493)
with tag `sha-7bb4ca09813d4a4a83e0f4d59323fdd1581e2b5e`. Independent anonymous
manifest/config checks matched the published digests, platform and source revision.
Image scans have no critical/high findings; remaining medium, low and unknown
matches are recorded in the review. Production qualification remains open.

# Native WAL ingestion and quorum completion - experimental changeset

Adds an opt-in replacement WAL data path with one elected sender, bounded
authenticated COPY pipelines, contiguous-frame batching, isolated storage-ingest
workers and selective durable-prefix completion notifications. Application SQL
and connection protocols remain unchanged. Local fsync, complete-record quorum
proof, term/generation fencing and joint-membership rules remain required.
The unsuccessful eventfd latch experiment is excluded from this changeset.

Controlled RAM-only ABBA comparisons measured 47,402 versus 21,510 TPS at
32 clients (2.204x), and 58,767 versus 25,718 TPS at 64 clients (2.285x).
Each whole system shared eight CPUs, including clients and storage services.
A separate native PostgreSQL control averaged 118,622 TPS at 64 clients;
the candidate reaches 49.5% of that local-durability reference. These results
do not measure S3, persistent-media IOPS, multi-zone latency or production capacity.
Document-storage and WAL gains were measured separately and are not multiplied.

Focused checks cover authenticated pipelined appends, conflicting retries,
stale-term rejection, one-node availability, quorum blocking, cancellation,
control reconnects, idle-tail drain and acknowledged rows after process restarts.
The new path remains disabled by default and requires explicit experimental
compute and safekeeper configuration. Published development images package the
implementation without promoting it to a production-qualified default.
See the [architecture notes](docs/neon-production/architecture/RefactorPlan.md#durable-quorum-execution-refactor),
[recorded results](tests/neon/performance/quorum-io-results.json) and
[updated performance article](../blog.md).

# Native DOCB documents - experimental source changeset

Adds the opt-in `docb` base type through a packaged extension, with native immutable
TOAST deltas, selective range reads, fused JSON operator chains and standard
subscript assignment. Existing JSONB remains unchanged and no catalog-version bump
is required. Native casts retain existing JSON function/literal resolution; GIN,
B-tree and hash operator classes support normal indexing and comparison.

Bounded local screens show roughly 5x write throughput and 50x less WAL on small
updates to 64 KiB documents with synchronous Neon quorum commits. Current-value metadata
caching removes a measured projection regression, while consolidated roots avoid
replay chains and repeated full-document rebases.
Focused checks cover MVCC, rollback, cross-row/array copying, held cursors, binary
COPY, rewrites, native crash restart, physical replay and logical-slot fencing.
Neon wake/branch checks use disposable local storage, without S3 or retained data.
The normal engine build passed all 231 PostgreSQL regression tests. The latest
GIN screen averaged 9,680 durable DOCB updates/sec against 1,705 Neon JSONB,
with separate best-effort DOCB at 14,872 and unmodified PostgreSQL JSONB at 3,928.
These are short RAM-backed measurements, not production capacity claims.

Compute-control HTTP listeners now bind before spawning their serving tasks;
bind failures propagate before PostgreSQL starts instead of leaving readiness
waiting while the database runs. Two listener tests and an occupied-port
integration check cover the failure. Diagnostic fixture ports avoid the Linux
ephemeral client range, and subsequent durable branch/wake checks pass.

Follow-up compression checks found that repetitive content generated less WAL
with JSONB than DOCB. Full DOCB bases now use the column's pglz/LZ4 compression
only when they fit in one TOAST chunk and save at least 75%; other bases stay
seekable and uncompressed. No storage-format change is needed. This reduced
allocated DOCB relation space from about 3.0 MB to 0.84 MB in a small local fixture;
JSONB remained smaller at about 0.37 MB and generated less WAL for that data.
The [compression screen and results](tests/neon/performance/docb-compression-results.json)
are separate from the durable Neon benchmark. Native and Neon checks cover
compressed bases, late projections and the EXTERNAL opt-out.

CDC slots select full-value writes; compressible full values and large structural
edits retain tradeoffs. This is not a published OCI release or a production
storage-format qualification. See [deployment and compatibility details](../DEPLOY.md#native-docb-documents-experimental).
The [performance article](../blog.md) and
[recorded benchmark summary](tests/neon/performance/docb-results.json) accompany
the source changes. Local diagnostics and database fixtures are excluded.

# Configurable commit loss tolerance - unpublished source changeset

Database YAML/API and Compose support `durable`, `bounded-async` (roughly good),
and explicit `best-effort` acknowledgements. Enterprise fleets permit the latter
two only with `allowAsyncCommits: true`. The default remains durable quorum.
Best effort bypasses remote admission bounds for asynchronous commits while
preserving safekeeper disk flushing, explicitly synchronous transactions, and
quorum drain before planned scale-to-zero. It has no time-bounded acknowledged
loss guarantee. Wake verifies the requested runtime policy.

A small RAM-backed eight-CPU-total comparison measured approximately 2x JSONB/GIN
throughput and 3.5x WAL-only throughput over synchronous quorum. This changes
acknowledgement guarantees; it is not a strict-durability speedup or production
capacity qualification. Core C compilation, default-off API/privilege checks,
quorum-pause/drain checks and focused controller tests passed. Coordinated OCI
publication is still required. See [commit profiles](../DEPLOY.md#commit-profiles).

# Statement telemetry and idle-aware collection - source changeset

Managed compute preloads `pg_stat_statements` and enables it idempotently in
declared databases and internal `postgres` during native startup. Optional
library changes cannot remove the mandatory telemetry baseline.

Private compute-control insights use the internal database with bounded SQL
timeouts and report collection failures explicitly. Idle detection uses
role-filtered application statement counters for internal `postgres`; repeated
telemetry connections no longer renew customer demand. Short-lived customer
SQL, including a spoofed monitoring application name, remains visible. Dormant
observation never connects to SQL or wakes compute. Public/customer SQL paths
still represent demand; external collectors must scrape only running native
compute endpoints and retain history outside the sleeping database.

Publication requires a small tmpfs-only PostgreSQL check proving statement
metrics, idempotent extension activation and idle behavior during real monitoring
session churn. No benchmark data, storage fleet or S3 fixture is created.

# Packaged extensions and connection guidance - source changeset

Source builds include PostgreSQL Anonymizer 3.3.2, Apache DataSketches 1.7.0
(C++ core 5.2.0), pgvector 0.8.7, Apache-only TimescaleDB 2.31.0 and
`pg_textsearch` 1.5.1 for BM25. PostgreSQL full-text search remains built in.
Sources are pinned and hash-checked; runtime images retain licenses, file hashes
and an extension SBOM. Timescale-Licensed features and telemetry are excluded.

Database YAML/API and Compose accept an allowlisted `preloadLibraries` selection;
branches inherit it when omitted. Standard per-database `CREATE EXTENSION`
activation is separate from startup loading. The compute image build runs a
small offline check for masking, sketches, indexed text/vector search,
hypertables and restart using disposable tmpfs. See
[configuration and SQL examples](../DEPLOY.md#packaged-postgresql-extensions).
These additions require rebuilt compute/pageserver/controller images; prior
published tags and deployment digests are unchanged.

Proxy connection errors now link to Klustr documentation, and private local
connection files are excluded from Git and Docker contexts. DEPLOY.md documents
hostname/SNI routing without a required client endpoint selector and distinguishes
extension installation from startup preloading. The certificate SAN routing fix
is already present in the preceding source build. Gateway TLS termination with
different frontend/backend certificates still requires an authentication
integration fix; this changeset does not claim that public pgAdmin path is fixed.

Release-branch pushes now build and publish the coordinated seven-image set.
The independent controller workflow publishes `controller-sha-<commit>` rather
than overwriting the coordinated release's `sha-<commit>` tag.
The coordinated controller embeds the six runtime digests from its own build;
publication verifies those references against GHCR. This prevents an upgraded
operator from provisioning the older images in standalone deployment examples.
GitHub Actions now pin releases declaring the Node 24 runtime, including checkout,
Node setup, artifact transfer and Buildx setup. The controller workflow verifies
an artifact upload/download round trip; application Node remains 24.19.0.
Hosted OCI builds reclaim unused CodeQL, Swift, Haskell, Boost and Conda SDKs
in addition to Android/.NET. Disk diagnostics run before and after cleanup;
the 32 GiB minimum remains enforced before compilation.

# Commit-guard wakeups — unreleased changeset

Quorum/frontier progress directly wakes waiting native commit-guard backends,
removing avoidable delay from the 10 ms polling interval. Durability predicates,
bounded-async limits and post-commit cancellation semantics remain enforced;
the timer remains a fallback. Application SQL and on-disk formats are unchanged.

The synchronous benchmark now enables the deployed guard and checks cancellation
without false success. Recovery verification distinguishes acknowledged writes
from cancelled transactions whose committed outcome is unknown to the client.

Validation: the extension compiled and passed local quorum-loss, cancellation,
recovery, compute-file-loss and sleep/wake checks. Short in-memory JSONB screens
measured a 7.7× durable throughput improvement and unchanged bounded-async
throughput. See [measurement scope and results](docs/neon-production/CURRENT-CANDIDATE.md#local-commit-guard-optimization-source-candidate).
Persistent-disk/S3 performance and production qualification remain open; this
changeset is not included in the published images.

# Enterprise fleet controller — source update

- Database REST/YAML definitions share inherited fleet policy; backup scheduling
  uses effective policy. Conflicting newcomers no longer stop the established
  fleet, and retirement blocks new database activation and provisioning.
- OIDC issuance and management outcomes preserve verified actor/SQL identity
  correlation. DNS validation runs before storage identity is frozen, and compute
  images come from one immutable packaged release authority.
- Controller source separates application commands, domain policy, HTTP adapters,
  infrastructure and composition. CI checks public contracts, dependency boundaries,
  lint, behavior regressions and generated deployment freshness.
- Whole-storage shutdown rejects inventories missing known managed tenants or
  timelines instead of accepting an incomplete remote-durability proof.

- Native database OAuth is an explicit `identity.database.oauth` fleet setting,
  separate from management OIDC and the SCRAM credential-exchange API. The source
  build installs the PG18 `klustr_oauth` validator and OAuth-capable libpq, and
  carries `OAUTHBEARER` through the proxy to PostgreSQL over verified TLS.
  Token checks enforce issuer, audience, expiry, scope, group/SQL-role and
  tenant/project bindings. Endpoint-bound mTLS protects validator callbacks;
  validator outages reject new native logins; introspection outages reject cache
  misses and expired entries. Existing published RC5 digests need replacement
  with matching rebuilt compute, proxy and controller images.
- Management and database audiences can independently select JWT validation or
  authenticated RFC 7662 introspection for opaque tokens. Introspection credentials
  are projected from referenced Secrets, support Basic or form client authentication,
  rotate without reusing old credential-bound entries. Active metadata is cached
  for 30 seconds by default (`cacheSeconds: 0`–`60`), capped by token expiry;
  concurrent checks coalesce. Invalid results and errors are not cached, and
  expired entries fail closed on outages. Revocation affects new logins after
  the configured cache interval; existing sessions are not terminated.
- Proxy SNI routing honors certificate DNS SANs, including bootstrap certificates
  with generic CNs. Enterprise auth-cache arguments include every required field.
- A namespace-scoped `NeonFleet` operator provisions the checked-in architecture
  from YAML or Kubernetes APIs and exposes fleet updates through management APIs.
- Customer OIDC validates management roles and database tenant/project bindings;
  a short-lived credential exchange supports ordinary PostgreSQL TLS/SCRAM clients.
  A managed data-only role avoids delegating Neon's privileged application owner.
- Three-zone safekeeper affinity and durable profiles enforce the selected WAL
  quorum layout. External HA metadata PostgreSQL is optional and separately managed.
- Basic OIDC-to-PostgreSQL JSONB write/read and expiry passed locally. The operator
  rejects missing physical zones. Real zone-loss recovery and automatic writer
  fencing are not qualified; status does not claim automatic failover readiness.
- Native engine/storage image references advance to the published RC5 digests;
  these new controller features are not part of the immutable RC5 controller tag.

# Neon PostgreSQL 18.6 — 18.6-rc.5

RC5 rebuilds all seven Linux AMD64 images with deployment, lifecycle and recovery
support. The PostgreSQL engine/runtime performance limits remain unchanged.

- Explicit suspend/resume and retain/purge API operations, with sticky wake
  blocking, safe drain and dependent-branch/backup protection.
- Root history-window policies, native copy-on-write cloning/PITR to new branches,
  and `NeonBackup` read-only snapshots with optional schedules and retention.
  Snapshots share primary object storage; independent DR exports remain external.

- Checked-in Docker Compose and Kubernetes/Kustomize YAML provision the broker,
  two pageservers, three safekeepers, metadata PostgreSQL, storage controller and proxy.
- Shared bootstrap accepts S3 configuration and optional tenants; retains generated
  TLS/SCRAM/storage credentials and creates PG18 tenants, timelines and endpoints.
- Compose can drain and stop/start compute through the Docker API. Kubernetes
  retains its drain-before-zero behavior. Both support idle/never policies.
- Declarative `NeonDatabase` resources select provider-owned size/tier presets,
  PostgreSQL memory/connection settings, read admission budgets and secondary placement.
- Kubernetes watches and authenticated management/event webhooks drive continuous
  provisioning. KEDA external-push scaling uses mutual TLS and drain-aware scale
  subresources rather than directly scaling PostgreSQL Deployments.
- Storage placement/sharding and safekeeper membership hooks persist routing and
  reload active compute. Size changes use a guarded, drained restart.
- `NeonStorageFleet` can suspend all database/storage worker Pods after the final
  compute sleeps and S3's generation-validated frontier covers its WAL. Gateway,
  lifecycle control and Kubernetes/KEDA remain available to wake the stack.
- A local full-fleet cold wake/readback passed in about 20 seconds with cached
  images and an already-running worker; this is one integration sample, not an SLA.
- Physical node provisioning/fencing, project HTTP/SNI routing, hard write-I/O
  isolation and production HA/RPO qualification remain open. Existing native-PG
  performance measurements are unchanged; near-native throughput is not certified.

The updated controller is published under source tag
`sha-1d895c7dcc2fb31e9dc480cf8cd9bd385a55532c` and pinned by digest in deployment
YAML. The RC4 controller does not contain these changes. Storage/compute manifests
pin the existing RC4 digests.

# Neon PostgreSQL 18.6 — 18.6-rc.4

This release candidate builds PostgreSQL and the Neon data plane from one
source-controlled checkout and publishes seven Linux AMD64 OCI images.

- PostgreSQL 18.6 engine with the Neon PG18 integration and visibility-map redo fixes.
- Pageserver, safekeeper, storage controller, storage broker, proxy and compute management built directly from checked-in source.
- Native bounded asynchronous commit admission, durable drain/frontier tracking,
  PID-file locking repair, S3-compatible transport handling and startup-cache repair.
- Loopback-only unauthenticated compute management API and a bounded SCRAM
  iteration count in the proxy protocol implementation.
- Minimal non-root images, read-only image smoke checks, pinned dependencies,
  source revision labels, OCI archives, SHA-256 checksums and a registry digest manifest.
- Kubernetes tenant/compute lifecycle controller with a five-minute idle default,
  `never` suspension policy and per-database overrides. A never-suspend database
  keeps its shared compute running. Applications continue to use ordinary PostgreSQL SQL and JSONB.

GitHub Actions runs focused controller checks, the standard PostgreSQL regression
suite, protocol authentication checks and image startup checks before publication.
Pull requests receive read-only checks and never publish packages.

## Qualification limits

This is a release candidate for integration, not a production certification.
Production controller HA, cross-worker fencing/migration, credential rotation,
full storage failure-domain deployment and sustained-load recovery qualification
remain open. Provisioned Neon storage, durable S3 and controller metadata PostgreSQL,
ComputeSpecs and TLS/SCRAM Secrets are required; the images do not provision a
complete managed service by themselves.

The 85% native-PostgreSQL throughput goal has not been met. The prior small JSONB
comparison reached approximately 36% of asynchronous native PostgreSQL throughput
under the matched total CPU budget. No new performance claim is made for this
release. Transparent JSONB delta storage and selective physical projection are
not implemented. The opt-in fast profile's one-second acknowledged-tail recovery
bound has not been certified under sustained load. PostgreSQL page checksums
remain unsupported by the Neon page reconstruction path.

Use digest-pinned image references from `release-manifest.json`. RC tags update
`candidate`; stable tags alone update `latest`. An RC never advances `latest`.
Public OCI archives can be verified with `SHA256SUMS` and loaded using `docker load`.
