ARG NGINX_BASE=nginx@sha256:83cc137be6094da4a311e2882a048eb15d463ff06250f4c05dd611d27468bdce

FROM ${NGINX_BASE}

RUN apk upgrade --no-cache

COPY nginx.conf /etc/nginx/nginx.conf
COPY default.conf /etc/nginx/conf.d/default.conf

USER 101:101

EXPOSE 8080

ENTRYPOINT ["nginx"]

CMD ["-g", "daemon off;"]
