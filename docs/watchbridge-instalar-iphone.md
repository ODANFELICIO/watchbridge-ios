# Como instalar o WatchBridge no seu iPhone

O iPhone não instala app de fora da App Store do mesmo jeito que o Android instala APK. São 3 rotas, da mais simples para a mais definitiva.

## Rota 1 — Mac + Xcode (grátis, se você tiver um Mac)

1. Instale o Xcode pela App Store do Mac.
2. Instale o XcodeGen: `brew install xcodegen`
3. Na pasta `ios/`, rode: `xcodegen generate`
4. Abra `WatchBridge.xcodeproj`, conecte o iPhone com cabo, escolha seu iPhone como destino.
5. Em **Signing & Capabilities**, marque *Automatically manage signing* e escolha sua conta Apple (grátis serve).
6. Aperte o ▶ (Run). No iPhone, vá em **Ajustes → Geral → VPN e Gerenciamento de Dispositivo** e confie no certificado.
7. Com conta grátis, o app expira em 7 dias — basta rodar de novo pelo Xcode para renovar.

## Rota 2 — Sem Mac: build na nuvem + SideStore

1. Suba esta pasta para um repositório seu no GitHub (pode ser privado).
2. O arquivo `.github/workflows/build-ios.yml` já está pronto: na aba **Actions**, rode *Build WatchBridge IPA*. Ele gera um `.ipa` sem assinatura.
3. Baixe o IPA gerado.
4. No iPhone, instale o **SideStore** (sidestore.io) seguindo o guia deles — precisa de um computador uma única vez para a instalação inicial, depois renova pelo Wi-Fi.
5. Abra o SideStore → **My Apps → +** → escolha o IPA do WatchBridge.
6. Confie no certificado em **Ajustes → Geral → VPN e Gerenciamento de Dispositivo**.

Com Apple ID grátis, o SideStore renova o app automaticamente a cada 7 dias se estiver na mesma rede Wi-Fi.

## Rota 3 — Conta Apple Developer (US$ 99/ano) + TestFlight

1. Assine o Apple Developer Program com seu Apple ID.
2. No Xcode (Rota 1), arquive o app e envie para o App Store Connect.
3. Ative o TestFlight e instale pelo link — válido por 90 dias por build, sem cabo.

## Primeiro uso no iPhone

1. Abra o WatchBridge e escolha o modelo do seu relógio na tela inicial.
2. Permita Bluetooth quando o iOS pedir.
3. Aba **Buscar** → toque em *Buscar relógios* → toque no seu relógio na lista.
4. Aba **Sincronizar** → permita Contatos e ligue o servidor local; o app mostra o endereço (ex.: `http://192.168.0.10:8765`) para digitar no app do relógio.
5. Aba **Saúde** → permita gravar batimentos no Apple Saúde, se quiser.

## Watch4 em diante: o passo que vem antes

Se o relógio nunca foi configurado, ele precisa de **um Android uma única vez** para a configuração inicial (conta Google, Wi-Fi, atualizações). Depois disso:

1. Instale o app do relógio seguindo `INSTALAR-NO-RELOGIO.md` (ADB por Wi-Fi, passo a passo com cliques).
2. No relógio, abra o WatchBridge e toque em *Conectar ao iPhone*.
3. No iPhone, aceite o pareamento Bluetooth.
4. No iPhone, ligue **Ajustes → Bluetooth → (i) do relógio → Compartilhar Notificações do Sistema**.
5. Teste: peça para alguém te mandar uma mensagem — ela deve aparecer no relógio.

## Problemas comuns

- **Relógio não aparece na busca:** ele pode estar conectado a outro celular. Desconecte lá ou coloque o relógio em modo de pareamento.
- **Notificação não chega:** o pareamento ANCS só acontece quando o app do relógio pede. Reabra o companheiro no relógio e aceite de novo no iPhone.
- **Servidor local não abre:** iPhone e relógio precisam estar no mesmo Wi-Fi, e o iOS precisa da permissão de Rede Local (Ajustes → WatchBridge → Rede Local).
