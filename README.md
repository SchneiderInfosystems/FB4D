# FB4D – The OpenSource Cross-Platform Library for _Firebase_

The _Google Firebase Cloud Database_ powers countless mobile and web applications globally, supported by numerous language-specific libraries. For Delphi, the cross-platform library **FB4D** supports the _Firestore Database_, the _Firebase Realtime Database_, the _Firebase Storage_ (for file storage), _Firebase Functions_ (for calling server functions), and _Vision ML_, and _Gemini AI_. For authentication, **FB4D** currently supports email/password authentication, login by using a Google Account, anonymous login, and **Multi-Factor Authentication (MFA)** with TOTP. 

The library builds on the _Firebase REST-API_ and provides all functionality with synchronous and asynchronous methods for use within GUI applications, services, and background threads. Both frameworks _VCL_ and _Firemonkey_ are supported. The library is a pure source code library that relies on class interfaces. To promote highly readable and concise application code, the library incorporates a fluent interface design.

### Wiki

This project offers a [wiki](https://github.com/SchneiderInfosystems/FB4D/wiki). Eight cross-platform sample applications based on Firemonkey and three VCL sample applications and a [Getting-Started](https://github.com/SchneiderInfosystems/FB4D/wiki/Getting-Started-with-FB4D) on the wiki will help you to start working with the library. For more detailed questions, the [interface reference](https://github.com/SchneiderInfosystems/FB4D/wiki/FB4D-Interface-Reference) will provide the answers you need.

You can find more learning videos on the following [YouTube channel](https://www.youtube.com/channel/UC3qSIUzdGqoZA8hcA31X0Og).

### Major Change log

This log informs about major interface changes and significant library enhancements that need the attention of users of this library.

- December 2026: Update _delphi-jose-jwt_ submodule to v4.3.0 (pluggable crypto provider architecture with pure-Pascal _CryptoLib4Pascal_ support for iOS/Android and _TaurusTLS_ support for OpenSSL 1.1/3.x/4.x), add `CryptoLib4Pascal` / `HashLib4Pascal` / `SimpleBaseLib4Pascal` submodules with `Scripts\BuildCryptoLib.bat`, remove the iOS restriction in `TTokenJWT.VerifySignature`, and add `ITokenJWT.VerifyClaims` (using `IFirebaseConfiguration.ProjectID` automatically);
- November 2026: Integration of MFA and login via Google account into the self-registration process for both GUI patterns (FMX and VCL). 
- April 2026: Add support for Multi-Factor Authentication _MFA_ using Time-based One-Time Passwords (TOTP). New methods for TOTP enrollment, verification, and MFA-aware sign-in. A new cross-platform sample application _MultiFactorAuthentication_ demonstrates the complete workflow;
- March 2026: _Firestore_ extended Methods: Add support for batch operations (BatchWrite, BatchGet), aggregation queries (Count, Sum, Avg), and resolve memory leaks in asynchronous Firebase requests;
- April 2025: _Gemini AI_: Add support for system instructions and modality request for text, image and audio;
- March 2025: Add authentication by using Google Accounts. The _DemoFB4D_ App demonstrates the functionality after setting up the Firebase Project for using this auth provider. Check the wiki for details;
- October 2024: _GeminiAI_ service added, a new tab in the _DemoFB4D_ App demonstrates the functionality;
- August 2024: Refactoring and many improvements in _DemoFB4D_ App;
- June 2024: Adding _TOTDMapperOptions_ to control the behavior of the Object-To-Doc mapper. The simple FMX demo application _FSObj2Doc_ demonstrates the Object-To-Document Mapper and has been added to the FB4D Samples project group. Add _IFirestoreWriteTransaction.TransformDoc_ for SetServerTime, Increment, Maximum, Minimum;
- February 2024: Migrate to Delphi Athene;
- December 2023: The Object to Document Mapper lets you quickly sync your Pascal objects to the Firestore database by deriving your own class from _TFirestoreDocument_ and adding member variables. All member variables are automatically written to the document and read from the document. The sample application _FSObj2Doc_ demonstrates the functionality;
- October 2023: Firestore database write transaction supports deleting documents too. The _Auth_SelfReg_VCL_ demo application explains all options of the self-registration workflow;
- June 2023: Firestore database supports write transactions;
- October 2022: Interface for _ML Vision_ service added;
- April 2021: Revised _RT DB_ Listener;
- March 2021: New optional cache to accelerate the repeated access to storage objects. Additional _IFirebaseStorage.GetAndDownload_ method to simplify the download from the storage. [See more details](https://github.com/SchneiderInfosystems/FB4D/wiki/FB4D-Reference-IFirebaseStorage#optional-cache-for-storage-objects)  
New option in _FB4D.SelfRegistrationFra_ framework to support entering display name and uploading profile image when registering a new user. [See more details](https://github.com/SchneiderInfosystems/FB4D/wiki/Self-Registration-Workflow#optional-user-profile-image)  
Real-Time database creation has changed within the Firebase Console. The Firebase ID is no longer sufficient to access newly created RT DBs. A Firebase URL is now required, which can also include the server location. [See more details](https://github.com/SchneiderInfosystems/FB4D/wiki/FB4D-Reference-IRealTimeDB#create-an-instance-for-the-interface-irealtimedb).  
A new listener detects changes within the Firestore Database without pooling. [See more details](https://github.com/SchneiderInfosystems/FB4D/wiki/FB4D-Reference-IFirestoreDatabase#firestore-listener).

### Prerequisites

The sample projects are developed and prepared for **Delphi 13 Florence** (13.2).

🔺 This library requires at least **Delphi 11.0 Alexandria**🔺. 

#### Hint: Support from Delphi 10 Seattle to Delphi 10.2 Tokyo has been discontinued since the introduction of the Firestore Listener in March 2021. Delphi 10.3 Update 1 and earlier versions are no longer supported because of an issue in the RTL. Delphi 10.4 Support is removed since FB4D V1.8.0 because of missing TBase64StringEncoding. 

Delphi is a registered trademark of [Embarcadero Technologies, Inc](https://www.embarcadero.com/de/products/delphi).

### Supported Platforms

**FB4D** is developed in pure object Pascal and can be used with _Firemonkey_ on all supported platforms. The library and its sample projects are currently tested with Win64/Win32, Mac64/32, and Linux64 by using FMXLinux, iOS64, and Android. (Hint to mobile platforms: Since _delphi-jose-jwt_ v4.1.0+, `TokenJWT` signature verification works on iOS without OpenSSL by registering the pure-Pascal _CryptoLib4Pascal_ provider `TJOSECryptoLibProviders.Register` from `JOSE.Providers.CryptoLib`. On Android, both OpenSSL `.so` libraries and _CryptoLib4Pascal_ can be used). For more information about crypto providers and OpenSSL see [Crypto Providers & OpenSSL](https://github.com/SchneiderInfosystems/FB4D/wiki/Getting-Started-with-FB4D#install-openssl--crypto-providers).

#### Hints for Windows 

In the _DemoFB4D_ app, the Edge web browser is used to display Markdown as HTML and PDF. To do this, it is necessary to install the WebView2 SDK or at least copy the WebView2Loader.dll into your executable directory. Read more about WebView2 and TWebBrowser on Embarcadero's Wiki. This upgrade is only necessary under Win32 and Win64. 

#### Limitation on Android for VisionML

_AnnotateFile_ is limited to PDF only, as GIF support does not work due to [RSP-17682](https://quality.embarcadero.com/browse/RSP-17682), and the TIF image format is not yet supported.

#### Limitation on iOS for VisionML

_AnnotateFile_ is limited to PDF only, as the GIF and TOF image format is not yet supported by FMX.Graphics. You cannot convert a _TBitmap_ to one of the image formats required by VisionML with the standard library.
 
#### Limitation on Linux64

FmxLinux is once again available in GetIt. This means that cross-platform applications can continue to be created with FmxLinux and are executable. However, problems with outdated web browser integration have been identified in Ubuntu 24. 

### Submodules

**Important note about path changes:** 
Since the introduction of Gemini AI (V1.6.5.631) the folder JOSE has been moved to _submodules/delphi-jose-jwt_ because the additional submodule _Delphi-Markup_ was added. After GIT pull, please update both submodules with the Git Bash command `git submodule update --remote --merge` or use your favorite Git tool for this update. 

#### Delphi-JOSE-JWT

For authorization token verification and token content extraction this library uses the Delphi JOSE JWT library (v4.3.0+, supporting swappable crypto providers including _Default/OpenSSL 1.0.2_, _TaurusTLS/OpenSSL 1.1–4.x_, and pure-Pascal _CryptoLib4Pascal_ for iOS/Android — see `submodules/delphi-jose-jwt/Docs/providers.md`). Thank you, Paolo Rossi for your great library!

[github.com/paolo-rossi/delphi-jose-jwt](https://github.com/paolo-rossi/delphi-jose-jwt)

#### Delphi-Markdown

For converting markdown formatted text into HTML this library uses the Delphi Markdown Library. Thank you, Grahame Grieve for this great library!

[github.com/grahamegrieve/delphi-markdown](https://github.com/grahamegrieve/delphi-markdown)

#### DelphiZXingQRCode

FB4D supports Multi-Factor Authentication (MFA) via TOTP (Time-based One-Time Password). To implement the enrollment process in your application, we recommend using the DelphiZXingQRCode library to generate and display the required QR Code. This allows users to easily scan the shared secret into standard authenticator apps, such as Google Authenticator or Microsoft Authenticator, on their mobile devices.

[https://github.com/foxitsoftware/DelphiZXingQRCode](https://github.com/foxitsoftware/DelphiZXingQRCode)

#### CryptoLib4Pascal, HashLib4Pascal, SimpleBaseLib4Pascal

For OpenSSL-free JWT signature verification (required for `TOKENJWT` on **iOS**, and optional on Android/desktop), FB4D includes the pure-Pascal _CryptoLib4Pascal_ stack as submodules (`submodules/CryptoLib4Pascal`, `submodules/HashLib4Pascal`, `submodules/SimpleBaseLib4Pascal`). Run `Scripts\BuildCryptoLib.bat <BDSVersion> <Platform> <Config>` (e.g. `Scripts\BuildCryptoLib.bat 37.0 iOSDevice64 Debug`) to precompile the stack into a single flat DCU folder under `submodules\_build\CryptoLib\<Platform>\<Config>`, add that folder to your project search path, add `submodules\delphi-jose-jwt\Source\Common\JOSE.Providers.CryptoLib.pas`, and call `TJOSECryptoLibProviders.Register;` at startup.

* [github.com/Xor-el/CryptoLib4Pascal](https://github.com/Xor-el/CryptoLib4Pascal)
* [github.com/Xor-el/HashLib4Pascal](https://github.com/Xor-el/HashLib4Pascal)
* [github.com/Xor-el/SimpleBaseLib4Pascal](https://github.com/Xor-el/SimpleBaseLib4Pascal)

### AI Coding Assistant Skill

FB4D includes an agent skill at [`.agents/skills/fb4d/SKILL.md`](.agents/skills/fb4d/SKILL.md) for AI coding assistants (such as Antigravity, Cursor, Claude Code, or GitHub Copilot). It directs the assistant to `Source/FB4D.Interfaces.pas`, the FMX and VCL sample projects in `Samples/`, and the [FB4D Wiki](https://github.com/SchneiderInfosystems/FB4D/wiki) so generated Delphi code follows FB4D's interface-based design. To use it in your own Delphi project, copy the `.agents/skills/fb4d/` folder into your project's `.agents/skills/` directory.

# Sponsoring FB4D

We strongly recommend that anyone incorporating this open-source library into a commercial project considers sponsoring it. This support is crucial for maintaining and furthering the development of this valuable resource. [Read more about the benefits of sponsoring here](https://github.com/SchneiderInfosystems/FB4D/wiki/Sponsorships-and-Support-Request-for-FB4D).

Christoph Schneider, Schneider Infosystems AG, Switzerland
[www.schneider-infosys.ch](https://www.schneider-infosys.ch)  

![Logo FB4D](logoFB4D.png)

