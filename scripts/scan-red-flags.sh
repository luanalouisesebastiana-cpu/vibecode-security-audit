#!/usr/bin/env bash
# scan-red-flags.sh — varredura estática da skill vibecode-security-audit
# Uso: scan-red-flags.sh <diretorio-do-projeto>
# Saída: arquivo:linha + qual teste investigar. NUNCA imprime o valor de segredo,
# só o nome da variável/padrão e a localização. Sinal é suspeita, não prova:
# cada achado precisa do teste dinâmico correspondente da SKILL.md.
set -u
DIR="${1:-.}"
[ -d "$DIR" ] || { echo "diretorio nao encontrado: $DIR" >&2; exit 2; }

grep_code() { # padrao, rotulo
  grep -RInE --exclude-dir=node_modules --exclude-dir=.git --exclude-dir=dist \
    --exclude-dir=build --exclude='*.map' --exclude='*.lock' \
    -e "$1" "$DIR" 2>/dev/null | sed -E -e 's/((KEY|SECRET|SENHA|PASSWORD|TOKEN)[A-Za-z_]*[=])[[:space:]]*[^[:space:]]+/\1[REDACTED]/gI' -e 's/(=|:)[[:space:]]*["'"'"'][^"'"'"']{4,}["'"'"']/\1 "[REDACTED]"/g' \
    | while IFS= read -r line; do echo "  [$2] $line"; done
}

echo "== T3/T4 SEGREDO NO CODIGO DO CLIENTE OU NO SERVIDOR =="
grep_code 'service_role|SERVICE_ROLE|SUPABASE.*KEY|sk_live_|sk_test_|ADMIN_SENHA|admin_password|api[_-]?secret' 'T4/T5'
echo "== T5 ARQUIVO .env FORA DO .gitignore =="
find "$DIR" -name '.env*' ! -name '.env.example' -not -path '*/node_modules/*' -not -path '*/.git/*' 2>/dev/null | while read -r f; do echo "  [T5] $f"; done
if [ -d "$DIR/.git" ]; then
  git -C "$DIR" ls-files 2>/dev/null | grep -E '(^|/)\.env($|\.)' | grep -v 'env.example' | while read -r f; do echo "  [T5] .env COMMITADO: $f"; done
  git -C "$DIR" log --all --oneline -- '*.env' 2>/dev/null | head -3 | while read -r l; do echo "  [T5] historico git tocou .env: $l"; done
fi
echo "== T6 SUPABASE/FIREBASE NO CLIENTE =="
grep_code 'createClient\(|SUPABASE_URL|firebaseConfig|firestore\(\)' 'T6 conferir RLS/regras'
echo "== T3 CAMPO DE PAPEL/PLANO VINDO DO CLIENTE =="
grep_code 'body\.(role|is_admin|isAdmin|plan|plano|premium)|req\.body\.(role|is_admin)' 'T3'
echo "== T11 PREMIUM/PLANO DECIDIDO NO CLIENTE =="
grep_code 'localStorage\.(setItem|getItem)\([^)]*(premium|plan|pro|assinante)|sessionStorage\.(setItem|getItem)\([^)]*(premium|plan|pro)' 'T11'
echo "== T9 WEBHOOK DE PAGAMENTO =="
grep_code 'webhook' 'T9 conferir assinatura/HMAC + idempotencia'
grep_code 'constructEvent|verifySignature|createHmac|x-signature|webhook.*secret' 'T9 sinal BOM se presente no handler'
echo "== T7/T8 PRECO/TOTAL VINDO DO CLIENTE =="
grep_code 'body\.(price|preco|amount|total|valor)|req\.body\.(price|amount|total)' 'T7/T8'
echo "== T14 XSS: HTML CRU COM DADO DO USUARIO =="
grep_code 'dangerouslySetInnerHTML|innerHTML[[:space:]]*=|v-html|insertAdjacentHTML' 'T14'
echo "== T12 OTP/CODIGO DE VERIFICACAO =="
grep_code 'otp|verification.?code|codigo.*verifica|twoFactor|2fa' 'T12 conferir rate limit + expiracao'
echo "== T1 ROTAS ADMIN =="
grep_code '(/admin|/dashboard|/painel|/backoffice)' 'T1 conferir guarda no servidor'
echo "FIM. Cada linha e um sinal para o teste dinamico correspondente, nao uma falha provada."
