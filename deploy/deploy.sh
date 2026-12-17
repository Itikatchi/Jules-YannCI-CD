#!/usr/bin/env bash
# Déploie une image de tlc-api dans un environnement.
# staging : remplacement du conteneur (recreate) avec compose.staging.yml
# production : blue/green derrière le reverse proxy avec compose.production.yml
# Usage : deploy/deploy.sh <staging|production> <image> <tag>
set -euo pipefail
ENVIRONMENT="$1"
IMAGE=$(echo "$2" | tr '[:upper:]' '[:lower:]') # le registre exige des minuscules
TAG="$3"
PULL="${PULL:-1}" # PULL=0 pour un essai local avec une image déjà présente
export IMAGE
wait_for_version() { # $1 = URL de /health, $2 = version attendue
    local url="$1" expected="$2" deployed=""
    for _ in $(seq 1 15); do
    deployed=$(curl -fsS "$url" 2>/dev/null | grep -o '"version":"[^"]*"' \
    | cut -d '"' -f 4 || true)
    if [[ "$deployed" == "$expected" ]]; then
    echo "OK $url répond en version $deployed"
    return 0
    fi
    sleep 2
    done
    echo "ECHEC $url : version '$deployed', attendue '$expected'"
    return 1
}
if [[ "$ENVIRONMENT" == "staging" ]]; then
    export IMAGE_TAG="$TAG"
    [[ "$PULL" == "1" ]] && docker compose -f compose.staging.yml pull
    docker compose -f compose.staging.yml up -d --remove-orphans
    wait_for_version "http://localhost:8081/health" "$TAG"
    ation et déploiement continus - Étape 3 - Staging, production approuvée, déploiement sans coupure
    ORT - TLC - 2026-2027 Page 10 / 11
    exit 0
fi
# ---- production : blue/green
# L'état (couleur active, tag de chaque couleur) vit dans deux fichiers non versionnés
:
# proxy/active.conf et .env.
COMPOSE="docker compose -f compose.production.yml"
if [[ ! -f proxy/active.conf ]]; then
    echo "upstream api_active { server api-blue:8000; }" > proxy/active.conf
fi
touch .env
grep -q '^TAG_BLUE=' .env || echo "TAG_BLUE=$TAG" >> .env
grep -q '^TAG_GREEN=' .env || echo "TAG_GREEN=$TAG" >> .env
active=$(grep -o 'api-[a-z]*' proxy/active.conf | head -1 | cut -d- -f2) # blue ou green
if [[$active == "blue"]] then
    inactive="green"; 
    port=8083;
else
    inactive="blue";
    port=8082;
fi
# à compléter : en déduire la couleur inactive et son port hôte (blue : 8082, green : 8083)
echo "Couleur active : $active ; déploiement de $TAG sur $inactive"
# 1. mettre à jour le tag de la couleur inactive et la démarrer
var="TAG_$(echo "$inactive" | tr '[:lower:]' '[:upper:]')"
sed -i.bak "s/^$var=.*/$var=$TAG/" .env && rm -f .env.bak
[[ "$PULL" == "1" ]] && $COMPOSE pull "api-$inactive"
$COMPOSE up -d --remove-orphans
# 2. vérifier la couleur inactive directement, sans toucher au trafic
if ! wait_for_version "http://localhost:$port/health" "$TAG"; then
    echo "La couleur $inactive ne répond pas : la production reste sur $active"
    exit 1
fi
new_active="upstream api_active { server api-$inactive:8000; }"
echo $new_active > proxy/active.conf
$COMPOSE exec -t proxy nginx -t
$COMPOSE exec -t proxy nginx -s reload
wait_for_version "http://localhost:$port/health" "$TAG"
echo "Production basculée sur $inactive ($TAG) ; $active reste disponible pour revenir"