# Stage 1: Final Image
#
# PostgreSQL 19 (floating `postgres:19` = latest 19.x) with pgvector and
# PostGIS.
#
# VectorChord was removed on purpose (2026-12-09): nothing on this cluster
# uses vchord indexes, immich auto-detects and falls back to pgvector HNSW
# (officially supported via DB_VECTOR_EXTENSION=pgvector), and the upstream
# project (now supervc-stack/VectorChord) ships no pg19 build - latest
# release 1.1.1 (Feb 2026) covers pg14-pg18 only and the repo has been
# quiet since Aug 2026. If vchord is ever needed, run a dedicated pg<=18
# instance for that app instead of reviving it here.
FROM postgres:19

# pgvector: built from SOURCE at PGVECTOR_VERSION, not from apt. The PGDG
# trixie repo still only ships 0.8.x for postgresql-19, so apt cannot provide
# the 1.0 line yet. When PGDG catches up (or you want a different version),
# just bump the ARG - no other change needed.
# PostGIS comes from apt (postgresql-<major>-postgis-3).
# PG_MAJOR is an environment variable set in the official postgres image (e.g., "19");
# this ensures we build/install against the matching postgres version.
ARG PGVECTOR_VERSION=v1.0.0
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        postgresql-${PG_MAJOR}-postgis-3 \
        build-essential git ca-certificates \
        postgresql-server-dev-${PG_MAJOR} && \
    git clone --depth 1 --branch ${PGVECTOR_VERSION} \
        https://github.com/pgvector/pgvector.git /tmp/pgvector && \
    make -C /tmp/pgvector PG_CONFIG=/usr/lib/postgresql/${PG_MAJOR}/bin/pg_config && \
    make -C /tmp/pgvector PG_CONFIG=/usr/lib/postgresql/${PG_MAJOR}/bin/pg_config install && \
    rm -rf /tmp/pgvector && \
    apt-get purge -y --auto-remove build-essential git ca-certificates \
        postgresql-server-dev-${PG_MAJOR} && \
    rm -rf /var/lib/apt/lists/*

COPY docker-entrypoint-initdb.d/10-enable-postgis.sh /docker-entrypoint-initdb.d/10-enable-postgis.sh
