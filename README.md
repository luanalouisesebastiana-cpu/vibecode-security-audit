![Vibecode Security Audit — os 14 testes do hacker em apps feitos por IA](assets/banner.png)

# Vibecode Security Audit

![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)
![Tipo](https://img.shields.io/badge/tipo-Agent%20Skill-blue.svg)
![Versão](https://img.shields.io/badge/vers%C3%A3o-V2-orange.svg)
![Testes](https://img.shields.io/badge/testes-14-red.svg)

> **Skill de auditoria de segurança para apps feitos por IA (vibe coding).**
> Ela roda, na ordem em que um atacante testaria, os **14 testes** que escancaram as falhas
> mais comuns de apps gerados por IA — e só libera a publicação quando o app passa no portão.

---

## Para que serve

Você criou um app com Lovable, Bolt, Cursor, Claude Code, GPT ou outra IA. Ele **funciona**.
Mas funcionar não é estar seguro: app gerado por IA costuma validar regra só na tela, deixar
tabela de banco aberta, vazar chave secreta no código do navegador e aceitar webhook de
pagamento sem conferir assinatura.

Esta skill existe para **encontrar isso antes que um estranho encontre**:

- Para **quem cria SaaS e apps com IA** e vai colocar cliente (e dinheiro) dentro.
- Para **auditar o próprio app antes de publicar** — ou antes de cada release grande.
- Para transformar "acho que tá seguro" em **relatório com prova, teste a teste**.

Ela **não** é uma ferramenta de ataque a apps de terceiros: as regras de escopo mandam auditar
só app próprio ou com autorização explícita, usando apenas contas de teste.

## Os 14 testes

| # | Teste | O que ele prova |
|---|-------|-----------------|
| 1 | `/admin` aberto | Painel administrativo sem checagem de papel no servidor |
| 2 | IDOR | Trocar o ID na URL e ler o dado de outro usuário |
| 3 | Role forjada | Mandar `role: "admin"` no cadastro e nascer privilegiado |
| 4 | Chave exposta no navegador | Chave **secreta** (service_role, sk_live) no bundle/DevTools |
| 5 | Segredo no GitHub | `.env`, senha e token commitados, inclusive no histórico |
| 6 | Supabase sem RLS | Tabela de usuários aberta com a anon key pública |
| 7 | Preço manipulado | Editar o checkout para R$ 0,01 e o servidor aceitar |
| 8 | Carrinho adulterado | Quantidade negativa, item de outro usuário, total forjado |
| 9 | Webhook Pix falso | Pedido vira "pago" sem assinatura válida do PSP |
| 10 | Cupom infinito | Mesmo cupom repetido até o total ficar negativo |
| 11 | Premium via localStorage | Flag no navegador libera feature paga — inclusive na API |
| 12 | OTP adivinhável | Código de 6 dígitos sem limite de tentativas nem expiração |
| 13 | Prompt injection | Bot de suporte executa reembolso/ação ao "ignorar as instruções" |
| 14 | XSS armazenado | `<script>` no nome de usuário executando na tela de outra pessoa |

Para cada teste, a skill traz: **como executar, o sinal no código, a falha típica, o falso
positivo a evitar, a severidade (Crítica/Alta), a categoria OWASP e a correção** — quase sempre
a mesma raiz: preço, cupom, plano, papel e dono têm de ser decididos **no servidor**.

## Como funciona

```text
Inventário da stack
      ↓
Varredura automática no código (scripts/scan-red-flags.sh)
      ↓
14 testes dinâmicos, com contas de teste A e B
      ↓
Relatório: PASSOU / FALHOU / N/A + evidência + correção
      ↓
PORTÃO: Crítica reprovada = NÃO PUBLICAR
      ↓
Correção no servidor → RETESTE do mesmo teste → libera
```

**Dois modos:**

- **Triagem (30 min)** — só leitura de código + varredura. Entrega as suspeitas com severidade.
  Não libera publicação.
- **Completa** — triagem + os 14 testes dinâmicos + relatório + correção + reteste. É a que
  passa (ou barra) no portão.

## Instalação — passo a passo

### Opção A: Claude Code (recomendado)

```bash
# 1. Clone o repositório
git clone https://github.com/luanalouisesebastiana-cpu/vibecode-security-audit.git

# 2. Instale a skill na sua pasta de skills
mkdir -p ~/.claude/skills/vibecode-security-audit/scripts
cp vibecode-security-audit/SKILL.md ~/.claude/skills/vibecode-security-audit/
cp vibecode-security-audit/scripts/scan-red-flags.sh ~/.claude/skills/vibecode-security-audit/scripts/

# 3. Confira se o agente enxerga a skill
#    (peça: "quais skills de segurança você tem?") — ela aparece como vibecode-security-audit
```

### Opção B: outro agente compatível com Agent Skills

Copie `SKILL.md` (e a pasta `scripts/`) para a pasta de skills do seu agente, mantendo a
estrutura:

```text
<skills>/vibecode-security-audit/
├── SKILL.md
└── scripts/
    └── scan-red-flags.sh
```

### Opção C: sem agente nenhum (só o prompt)

Use a seção **"Prompt pronto"** no fim do `SKILL.md`: copie o texto, cole no ChatGPT, Claude
ou no agente que gerou o seu app, junto do código ou da URL, e ele devolve o relatório teste a
teste, com severidade e veredito do portão.

## Como usar

Com a skill instalada, peça em linguagem natural:

```text
"roda a vibecode-security-audit neste projeto"
"roda os 14 testes nesse app: <URL>"
"faz a triagem de segurança desse código"
"esse app tá seguro pra publicar?"
```

**Varredura rápida, sem agente** (só o script, em qualquer projeto):

```bash
bash scripts/scan-red-flags.sh /caminho/do/projeto
```

Ele devolve arquivo:linha para cada sinal (segredo hardcoded, `service_role` no frontend,
`.env` presente, webhook sem verificação, premium em `localStorage`...), **com o valor do
segredo redigido** — seguro para colar o resultado em relatório ou chat. Sinal é suspeita:
a falha só é confirmada no teste dinâmico correspondente.

## Exemplo de saída (relatório resumido)

```md
| #  | Teste          | Resultado | Severidade | Evidência mínima                  |
|----|----------------|-----------|------------|-----------------------------------|
| 1  | /admin aberto  | FALHOU    | Crítica    | /admin lista usuários sem login   |
| 6  | Supabase RLS   | FALHOU    | Crítica    | anon key lê a tabela users inteira|
| 9  | Webhook Pix    | PASSOU    | Crítica    | POST sem assinatura → 401         |
| 11 | Premium local  | PASSOU*   | Alta       | tela libera, API nega (observação)|

## Veredito do portão
NÃO PUBLICAR — motivos: T1 e T6 críticos reprovados.
```

## Estrutura do repositório

```text
vibecode-security-audit/
├── README.md                    ← você está aqui
├── SKILL.md                     ← a skill completa (método, testes, portão, prompt)
├── scripts/
│   └── scan-red-flags.sh        ← varredura automática no código
├── assets/
│   └── banner.png               ← a arte do topo
└── LICENSE                      ← MIT
```

## Regras de escopo (innegociáveis)

- Só auditar app **próprio** ou com **autorização explícita**.
- Só **contas de teste** — prova mínima, sem tocar em dado de usuário real.
- Segredo encontrado **nunca** aparece no relatório: só nome, arquivo e linha — e a ordem é
  **rotacionar**.

## Skill companheira

- [**saas-security-kit**](https://github.com/luanalouisesebastiana-cpu/saas-security-kit) —
  o guarda-chuva: organiza esta e as outras skills de segurança por fase do SaaS
  (construindo → pré-lançamento → produção). Esta skill é o portão da Fase 2 dele.

## Limites honestos

Estes 14 testes são a **porta de entrada**, não uma auditoria completa. Não cobrem lógica de
negócio profunda, dependências vulneráveis, SSRF, upload de arquivo nem infraestrutura
(a skill companheira cobre o roteiro desses). Um PASSOU aqui significa "resistiu a estes 14
testes nesta data" — nunca "app seguro" em absoluto.

## Origem

Transformada em skill a partir do Reel ["É o vibecodas"](https://www.instagram.com/reel/DgLcqMIoaTl/),
de Yago Rocha ([@o.yagorocha](https://www.instagram.com/o.yagorocha)), que lista os testes que
um hacker roda num app feito por IA. A V2 expandiu cada teste com método de execução, sinal no
código, severidade, mapa OWASP, notas por stack, varredura automática e portão de publicação.

## Licença

MIT — veja [LICENSE](LICENSE). Use, copie, adapte. Se melhorar, compartilhe.
