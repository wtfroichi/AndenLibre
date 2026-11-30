# Como instalar AndénLibre en iPhone e iPad con AltStore Classic

Como **AndénLibre** non está publicada na App Store oficial de Apple, podes instalala de balde no teu iPhone ou iPad mediante **AltStore Classic** (un xestor de aplicacións alternativo que asina a aplicación co teu propio Apple ID).

> **Que vas precisar?**
> * Un iPhone ou iPad con **iOS 18.0 ou superior**.
> * Un ordenador (**Mac** ou **Windows**) na mesma rede Wi-Fi ca o teléfono (só para a primeira configuración).
> * O cable USB do iPhone/iPad (para a primeira instalación).
> * A túa conta de **Apple ID** (recoméndase crear unha secundaria se o prefires, aínda que AltStore só a usa para enviar o certificado directamente a Apple).

---

## Paso 1: Instalar AltServer no teu ordenador

AltServer é o programa que permite instalar AltStore no teu iPhone desde o ordenador e renovar as aplicacións cada 7 días por Wi-Fi.

1. No teu ordenador (**Windows** ou **macOS**), entra na web oficial: [https://altstore.io](https://altstore.io)
2. Descarga **AltServer** para o teu sistema operativo e instálao.
   * **En Windows:** debes ter instalados **iTunes** e **iCloud** descargados directamente desde a web de Apple (non desde a Microsoft Store). Descomprime o arquivo `.zip` de AltServer e executa `setup.exe`.
   * **En macOS:** move **AltServer** ao cartafol **Aplicacións**, ábreo e na barra superior (preto do reloxo) preme na icona do diamante e selecciona **Install Mail Plug-in** (se usas macOS Ventura ou anterior) ou segue as indicacións en pantalla.

---

## Paso 2: Instalar AltStore no teu iPhone ou iPad

1. Conecta o teu iPhone ou iPad ao ordenador co **cable USB** e desbloquéao (se che pregunta *"Confiar neste ordenador?"*, preme **Confiar**).
2. Abre **AltServer** no ordenador:
   * **En Windows:** busca a icona do diamante na bandexa do sistema (abaixo á dereita, preto do reloxo).
   * **En macOS:** busca a icona do diamante na barra de menús superior.
3. Preme na icona de **AltServer** → **Install AltStore** → selecciona o nome do teu iPhone ou iPad.
4. Introduce o teu **Apple ID** e contrasinal cando cho pida.
5. Agarda uns segundos ata que apareza a icona de **AltStore** na pantalla de inicio do teu iPhone.

---

## Paso 3: Confiar no certificado e activar o Modo Programador

Antes de abrir AltStore no iPhone por primeira vez, cómpre autorizar o teu propio perfil en iOS:

1. No iPhone, vai a **Axustes → Xeral → Xestión de VPN e dispositivos**.
2. Baixo *App de programador*, preme no teu **Apple ID** e toca **Confiar en "[o teu correo]"** → **Confiar**.
3. Vai a **Axustes → Privacidade e seguridade → Modo programador** (abaixo de todo) e actívao. O iPhone reiniciaráse; ao acender, confirma que queres activar o modo programador.

---

## Paso 4: Engadir a fonte de AndénLibre e instalar a app

Unha vez teñas **AltStore** funcionando no iPhone, instalar **AndénLibre** faise cun só toque:

1. Abre **Safari** no teu iPhone e preme nesta ligazón directa:
   👉 **[Engadir fonte oficial de AndénLibre a AltStore Classic](https://andenlibre.rprieto.com/altstore)**
2. Safari preguntará *"Abrir esta páxina en AltStore?"* → preme **Abrir**.
   *(Se por calquera motivo non abre automaticamente, abre **AltStore**, vai a **Browse → Sources** arriba á dereita, preme no **`+`** e pega esta ligazón: `https://raw.githubusercontent.com/wtfroichi/AndenLibre/main/altstore/classic.json`)*
3. Na pantalla que aparece, preme **Add Source** (Engadir fonte).
4. Busca **AndénLibre** na lista de aplicacións da fonte e preme o botón verde **FREE** (ou **Install**).
5. Introduce o teu Apple ID se cho solicita por primeira vez para asinar a app. Cando remate a barra de progreso, **AndénLibre** xa estará lista na túa pantalla de inicio.

---

## Renovación semanal (automática por Wi-Fi)

Polas restricións das contas gratuítas de Apple, as aplicacións instaladas con AltStore caducan aos **7 días**:

* Non perdes ningún billete nin dato ao renovala.
* Sempre que o teu ordenador estea aceso con **AltServer** aberto e conectado á **mesma rede Wi-Fi** ca o iPhone, **AltStore renovará AndénLibre automaticamente** en segundo plano.
* Tamén podes renovala manualmente en calquera momento entrando en **AltStore → My Apps → Refresh All**.
