# WatchBridge — notas de build

Build do IPA: GitHub Actions (`.github/workflows/build-ios.yml`), disparado a cada push na branch `watchbridge`.
O IPA sem assinatura é publicado em partes na branch `ipa-parts` e como release/artefato da execução.
Instalação no iPhone: SideStore ou AltStore (ver `docs/watchbridge-instalar-iphone.md`).

Retry: run #1 nao alocou runner macOS arm64 (capacidade); novo push para reexecutar.
