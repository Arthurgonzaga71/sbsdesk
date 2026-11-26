# Arquitetura

```text
Técnico SBS ──HTTPS/MFA──> API SBS ──ticket HMAC curto──> cliente + hbbs/hbbr forkado
Cliente Windows <── aviso/aceite ── API SBS
Cliente Windows ══ P2P autenticado ══ Técnico (preferido)
Cliente Windows ── relay BR (hbbr) ── Técnico (fallback ou política relay obrigatório)
                         │
                    PostgreSQL: dispositivos, sessões, auditoria, chat cifrado
```

O cliente distribuído fixa endpoint e chave pública SBS; não oferece UI de servidor/chave e não aceita conexão direta por IP. O ticket contém técnico, dispositivo, sessão, expiração e política de relay. `hbbs` valida assinatura, expiração, bloqueio e associação; `hbbr` valida o mesmo antes de encaminhar. Renovação por heartbeat a cada 60 s dá prazo máximo de aproximadamente um ciclo para revogação.

P2P começa apenas após ticket válido. Caso falhe a conectividade autenticada ou a qualidade não cumpra a política, o cliente pede relay regional brasileiro. A meta de 80 ms é avaliada apenas com RTT de rede compatível; não é garantia sobre internet pública.
