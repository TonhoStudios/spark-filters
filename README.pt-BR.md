# Spark Filters

[English](README.md)

As regras que o escudo do [Spark Browser](https://github.com/BadTonho/SparkBrowser) usa para bloquear anúncios,
assinadas e publicadas aqui para poderem ser corrigidas sem uma nova versão do Spark. Quando o
YouTube muda o nome de um campo ou de uma classe de anúncio, a correção é uma edição em
[`rules/shield.json`](rules/shield.json).

## Como funciona

1. Você edita um arquivo em `rules/` e faz push na `main` (ou aceita um pull request).
2. O [workflow](.github/workflows/publish.yml) confere as regras, as assina com a chave Ed25519
   deste repositório e faz o commit do resultado em `published/` (por exemplo
   [`published/shield.json`](published/shield.json)).
3. O Spark baixa o arquivo publicado a cada poucas horas, confere a assinatura com a chave pública
   embutida nele e passa a usar as regras. As verificações em Rust valem na hora, e as páginas
   abertas depois recebem as novas regras de página.

O Spark carrega uma cópia das regras que valiam quando ele foi compilado, então o escudo funciona
sem este repositório.

## Regras

As regras são **dados, não código**: os scripts que as usam ficam no Spark. O pior que uma regra
errada pode fazer é esconder coisa demais ou de menos numa página.

`rules/shield.json`:

| Campo | O que o Spark faz com ele |
|-------|---------------------------|
| `min_spark` | A versão mais antiga do Spark que entende este arquivo. Versões mais antigas mantêm as regras que já têm. |
| `blocked_domains` | Requisições para esses hosts e seus subdomínios são bloqueadas, pelo Spark e dentro das páginas. |
| `hide_selectors` | Elementos escondidos em todos os sites (caixas de anúncio genéricas). |
| `youtube.player_ad_keys` | Campos removidos dos dados do player do YouTube, para o player não ter anúncios para tocar. |
| `youtube.hide_selectors` | Caixas de anúncio escondidas no YouTube. |
| `youtube.skip_selectors` | Botões de pular que o "Pular anúncios automaticamente" aperta. |
| `youtube.ad_player_classes` | Classes do player enquanto ele mostra um anúncio. |
| `youtube.ad_markers` | Elementos que indicam que um anúncio está tocando, para anúncios sem botão de pular. |

Verificações, feitas aqui pelo [`scripts/check-rules.sh`](scripts/check-rules.sh) e de novo pelo
Spark, que recusa o arquivo inteiro quando uma falha:

- Domínios são nomes de host em minúsculas com pelo menos um ponto (`example.com`, nunca `com`).
- Seletores têm de 1 a 200 caracteres e não contêm `{ } ; @ < >`, barra invertida, `/*` nem `*/`.
  Cada um vira uma regra CSS própria, então um seletor que o navegador não entende não afeta os
  outros.
- Chaves e classes são nomes simples (letras, números, `_` e `-`).

Para conferir um arquivo localmente (precisa de `jq`): `scripts/check-rules.sh rules/shield.json`.

## Arquivos publicados

```json
{
  "payload": "{\"schema\":1,\"kind\":\"shield\",\"serial\":3,\"published\":\"...\",\"rules\":{...}}",
  "signature": "<assinatura Ed25519 em base64 dos bytes do payload>"
}
```

O payload fica guardado como texto para que os bytes sejam exatamente os assinados. O `serial`
aumenta em um a cada mudança; o Spark nunca aceita um serial menor que um que já viu, então um
arquivo antigo não pode ser reaproveitado. Para conferir um arquivo publicado (precisa de `jq` e
OpenSSL 3): `scripts/verify.sh published/shield.json`.

## A chave de assinatura

- A chave privada é o secret `FILTERS_SIGNING_KEY` (Ed25519, PEM) do environment `signing`, que só workflows rodando a partir da `main` podem usar. Uma cópia fica
  guardada offline pelo mantenedor; ela nunca vai para o Git. Ela **não** é a chave do
  [spark-tools](https://github.com/TonhoStudios/spark-tools): regras nunca podem autorizar um programa.
- A chave pública é [`keys/signing-key.pub.pem`](keys/signing-key.pub.pem) e está embutida no
  Spark. O script de assinatura recusa um secret que não corresponda a ela.
- Para trocar a chave, adicione primeiro a nova chave pública ao Spark (ele aceita uma lista),
  lance uma versão do Spark e só depois troque o secret e este arquivo.

## Licença

[Licença Apache 2.0](LICENSE). Regras tiradas de outras listas devem manter as licenças dessas
listas e ser indicadas aqui.
