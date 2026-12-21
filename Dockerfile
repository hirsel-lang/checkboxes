# syntax=docker/dockerfile:1
FROM ubuntu:24.04 AS build
COPY --from=hirsel-toolchain / /opt/hirsel/
ENV PATH="/opt/hirsel:${PATH}"
WORKDIR /src
COPY hirsel.hdata hirsel.lock main.hirsel ./
COPY rules rules
COPY numbers numbers
COPY tests tests
COPY data data
COPY web web
RUN hirsel sdk ts . --locked --output web/sdk/board && hirsel build . --release --locked -o /tmp/checkbox

FROM ubuntu:24.04
WORKDIR /app
COPY --from=build --chmod=755 /tmp/checkbox /usr/local/bin/checkbox
COPY --from=build /src/web web
COPY --chmod=755 start /usr/local/bin/start-checkbox
RUN chmod -R a+rX web && mkdir data
ENTRYPOINT ["/usr/local/bin/start-checkbox"]
