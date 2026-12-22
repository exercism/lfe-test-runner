FROM hexpm/erlang:29.1-alpine-3.24.2

ENV REBAR_VERSION=3.27.0

RUN apk add --no-cache bash jq coreutils make

ADD --chmod=755 https://github.com/erlang/rebar3/releases/download/${REBAR_VERSION}/rebar3 /usr/local/bin/rebar3

WORKDIR /opt/test-runner

COPY bootstrap/ .
RUN make test
RUN rm -rf _build/test/lib/leap

COPY . .
RUN erlc -Wall -Werror -o runner runner/exercism_listener.erl runner/exercism_test_source.erl

ENV ERL_INETRC=/opt/test-runner/inetrc
ENTRYPOINT ["/opt/test-runner/bin/run.sh"]
