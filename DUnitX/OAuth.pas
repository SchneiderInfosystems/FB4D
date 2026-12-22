{******************************************************************************}
{                                                                              }
{  Delphi FB4D Library                                                         }
{  Copyright (c) 2018-2026 Christoph Schneider                                 }
{  Schneider Infosystems AG, Switzerland                                       }
{  https://github.com/SchneiderInfosystems/FB4D                                }
{                                                                              }
{******************************************************************************}
{                                                                              }
{  Licensed under the Apache License, Version 2.0 (the "License");             }
{  you may not use this file except in compliance with the License.            }
{  You may obtain a copy of the License at                                     }
{                                                                              }
{      http://www.apache.org/licenses/LICENSE-2.0                              }
{                                                                              }
{  Unless required by applicable law or agreed to in writing, software         }
{  distributed under the License is distributed on an "AS IS" BASIS,           }
{  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.    }
{  See the License for the specific language governing permissions and         }
{  limitations under the License.                                              }
{                                                                              }
{******************************************************************************}

unit OAuth;

interface

uses
  System.Classes, System.SysUtils,
  DUnitX.TestFramework,
  FB4D.Interfaces;

{$M+}
type
  UT_OAuthBase = class(TObject)
  protected
    fConfig: IFirebaseConfiguration;
    fUser: IFirebaseUser;
    {$IFDEF TOKENJWT}
    function EncodeBase64UrlNoPad(const S: string): string;
    function DecodeBase64Url(const S: string): string;
    function TamperBase64UrlMidChar(const S: string): string;
    {$ENDIF}
  public
    [SetupFixture]
    procedure GlobalSetup; virtual;
    [TearDownFixture]
    procedure GlobalTearDown; virtual;
  published
    procedure CheckAccessAndInitialState;
    {$IFDEF TOKENJWT}
    procedure TokenJWT_HeaderAndClaims;
    procedure TokenJWT_VerifySignature_Valid;
    procedure TokenJWT_VerifySignature_TamperedPayload;
    procedure TokenJWT_VerifySignature_TamperedSignature;
    procedure TokenJWT_VerifySignature_UnknownKid;
    procedure TokenJWT_VerifyClaims_Valid;
    procedure TokenJWT_VerifyClaims_WrongProjectID;
    procedure TokenJWT_VerifyClaims_ExpiredToken;
    procedure TokenJWT_VerifyClaims_WrongIssuer;
    {$ENDIF}
  end;

  [TestFixture]
  UT_OAuth = class(UT_OAuthBase)
  end;

  {$IF DEFINED(TOKENJWT) AND DEFINED(TOKENJWT_CRYPTOLIB)}
  [TestFixture]
  UT_OAuth_CryptoLib = class(UT_OAuthBase)
  public
    [SetupFixture]
    procedure GlobalSetup; override;
    [TearDownFixture]
    procedure GlobalTearDown; override;
  end;
  {$ENDIF}

implementation

uses
  System.JSON, System.NetEncoding,
  {$IF DEFINED(TOKENJWT) AND DEFINED(TOKENJWT_CRYPTOLIB)}
  // If ClpIAsymmetricKeyParameter is not found, run once:
  //   Scripts\BuildCryptoLib.bat 37.0 <Platform> <Config>
  // (FB4D.IntegrationTests.dproj also invokes this via its Pre-Build Event.)
  JOSE.Providers,
  JOSE.Providers.CryptoLib,
  {$ENDIF}
  FB4D.Configuration, FB4D.OAuth;

{$I FBConfig.inc}

procedure UT_OAuthBase.GlobalSetup;
begin
  fConfig := TFirebaseConfiguration.Create(cApiKey, cProjectID, cBucket);
  fUser := fConfig.Auth.SignInAnonymouslySynchronous;
  Assert.IsNotNull(fUser, 'Anonymous sign-in failed');
  Assert.IsNotEmpty(fUser.Token, 'Firebase ID token is empty');
  Status('Signed in anonymously for JWT tests, UID: ' + fUser.UID);
end;

procedure UT_OAuthBase.GlobalTearDown;
begin
  if assigned(fUser) and assigned(fConfig) then
  begin
    fConfig.Auth.DeleteCurrentUserSynchronous;
  end;
  fUser := nil;
  fConfig := nil;
end;

{$IF DEFINED(TOKENJWT) AND DEFINED(TOKENJWT_CRYPTOLIB)}
procedure UT_OAuth_CryptoLib.GlobalSetup;
begin
  TJOSECryptoLibProviders.Register;
  Status('Switched JOSE crypto provider stack to CryptoLib4Pascal (pure Pascal)');
  inherited GlobalSetup;
end;

procedure UT_OAuth_CryptoLib.GlobalTearDown;
begin
  inherited GlobalTearDown;
  TJOSECryptoLibProviders.Unregister;
  TJOSEProviders.RegisterProvider;
end;
{$ENDIF}

{$IFDEF TOKENJWT}
function UT_OAuthBase.EncodeBase64UrlNoPad(const S: string): string;
begin
  result := TNetEncoding.Base64URL.EncodeBytesToString(TEncoding.UTF8.GetBytes(S));
  result := result.Replace('=', '', [rfReplaceAll]).Replace(#13, '').Replace(#10, '');
end;

function UT_OAuthBase.DecodeBase64Url(const S: string): string;
begin
  result := TEncoding.UTF8.GetString(TNetEncoding.Base64URL.DecodeStringToBytes(S));
end;

function UT_OAuthBase.TamperBase64UrlMidChar(const S: string): string;
var
  Idx: integer;
begin
  Assert.IsTrue(S.Length > 2, 'Base64url part too short to tamper');
  result := S;
  Idx := (S.Length div 2) + 1;
  if result[Idx] = 'A' then
    result[Idx] := 'B'
  else
    result[Idx] := 'A';
end;
{$ENDIF}

procedure UT_OAuthBase.CheckAccessAndInitialState;
var
  Auth: TGoogleOAuth2Authenticator;
begin
  Auth := TGoogleOAuth2Authenticator.Create('test-client-id', 'test-client-secret',
    'openid email');
  try
    Assert.IsTrue(Auth.CheckAccess('test-client-id', 'test-client-secret'),
      'Matching credentials should pass CheckAccess');
    Assert.IsFalse(Auth.CheckAccess('wrong-client-id', 'test-client-secret'),
      'Mismatched client ID should fail CheckAccess');
    Assert.IsFalse(Auth.CheckAccess('test-client-id', 'wrong-client-secret'),
      'Mismatched client secret should fail CheckAccess');
    Assert.AreEqual(TGoogleOAuth2Authenticator.TAuthorizationState.idle,
      Auth.AuthorizationState, 'Initial state must be idle');
    Assert.IsNotEmpty(Auth.AuthorizationStateInfo,
      'AuthorizationStateInfo should not be empty');
  finally
    Auth.Free;
  end;
end;

{$IFDEF TOKENJWT}
procedure UT_OAuthBase.TokenJWT_HeaderAndClaims;
var
  JWT: ITokenJWT;
  Kid: TJSONValue;
  ClaimNames: TStrings;
  i: integer;
  Val: TJSONValue;
begin
  JWT := fUser.TokenJWT;
  Assert.IsNotNull(JWT, 'IFirebaseUser.TokenJWT is nil');
  Assert.IsNotNull(fConfig.Auth.TokenJWT, 'IFirebaseAuthentication.TokenJWT is nil');

  Assert.AreEqual('RS256', JWT.Header.Algorithm, 'Expected RS256 algorithm');
  Kid := JWT.Header.JSON.GetValue('kid');
  Assert.IsNotNull(Kid, 'JWT header kid is missing');
  Assert.IsNotEmpty(Kid.Value, 'JWT header kid is empty');
  Status('JWT header alg=' + JWT.Header.Algorithm + ', kid=' + Kid.Value);

  Assert.IsTrue(JWT.NoOfClaims > 0, 'JWT should contain claims');
  for i := 0 to JWT.NoOfClaims - 1 do
  begin
    Assert.IsNotEmpty(JWT.ClaimName[i], 'Claim name is empty at index ' + i.ToString);
    Assert.IsNotNull(JWT.ClaimValue[i], 'Claim value is nil for ' + JWT.ClaimName[i]);
    Assert.IsNotEmpty(JWT.ClaimValueAsStr[i], 'Claim string value is empty for ' + JWT.ClaimName[i]);
  end;

  ClaimNames := fUser.ClaimFieldNames;
  try
    Assert.IsTrue(ClaimNames.IndexOf('aud') >= 0, 'Missing claim aud');
    Assert.IsTrue(ClaimNames.IndexOf('iss') >= 0, 'Missing claim iss');
    Assert.IsTrue(ClaimNames.IndexOf('sub') >= 0, 'Missing claim sub');
    Assert.IsTrue(ClaimNames.IndexOf('iat') >= 0, 'Missing claim iat');
    Assert.IsTrue(ClaimNames.IndexOf('exp') >= 0, 'Missing claim exp');
    Assert.IsTrue(ClaimNames.IndexOf('user_id') >= 0, 'Missing claim user_id');
  finally
    ClaimNames.Free;
  end;

  Val := fUser.ClaimField('aud');
  Assert.IsNotNull(Val, 'aud claim value is nil');
  Assert.AreEqual(cProjectID, Val.Value, 'aud claim does not match ProjectID');

  Val := fUser.ClaimField('iss');
  Assert.IsNotNull(Val, 'iss claim value is nil');
  Assert.AreEqual('https://securetoken.google.com/' + cProjectID, Val.Value,
    'iss claim does not match Firebase issuer');

  Val := fUser.ClaimField('sub');
  Assert.IsNotNull(Val, 'sub claim value is nil');
  Assert.AreEqual(fUser.UID, Val.Value, 'sub claim does not match UID');

  Val := fUser.ClaimField('user_id');
  Assert.IsNotNull(Val, 'user_id claim value is nil');
  Assert.AreEqual(fUser.UID, Val.Value, 'user_id claim does not match UID');
end;

procedure UT_OAuthBase.TokenJWT_VerifySignature_Valid;
var
  StandaloneJWT: ITokenJWT;
begin
  Assert.IsTrue(fUser.TokenJWT.VerifySignature,
    'Valid Firebase ID token signature verification failed');
  StandaloneJWT := TTokenJWT.Create(fUser.Token);
  Assert.IsTrue(StandaloneJWT.VerifySignature,
    'Standalone TTokenJWT.VerifySignature failed for valid token');
  Status('Firebase ID token signature verified via Google X.509 certificate');
end;

procedure UT_OAuthBase.TokenJWT_VerifySignature_TamperedPayload;
var
  Parts: TArray<string>;
  PayloadJson: string;
  TamperedUid: string;
  TamperedToken: string;
  JWT: ITokenJWT;
begin
  Parts := fUser.Token.Split(['.']);
  Assert.AreEqual(NativeInt(3), NativeInt(Length(Parts)), 'JWT must have 3 parts');

  PayloadJson := DecodeBase64Url(Parts[1]);
  TamperedUid := fUser.UID;
  if TamperedUid[1] = 'A' then
    TamperedUid[1] := 'B'
  else
    TamperedUid[1] := 'A';
  PayloadJson := PayloadJson.Replace(fUser.UID, TamperedUid, [rfReplaceAll]);

  TamperedToken := Parts[0] + '.' + EncodeBase64UrlNoPad(PayloadJson) + '.' + Parts[2];
  JWT := TTokenJWT.Create(TamperedToken);
  Assert.IsFalse(JWT.VerifySignature,
    'Tampered JWT payload must fail signature verification');
end;

procedure UT_OAuthBase.TokenJWT_VerifySignature_TamperedSignature;
var
  Parts: TArray<string>;
  TamperedToken: string;
  JWT: ITokenJWT;
begin
  Parts := fUser.Token.Split(['.']);
  Assert.AreEqual(NativeInt(3), NativeInt(Length(Parts)), 'JWT must have 3 parts');

  TamperedToken := Parts[0] + '.' + Parts[1] + '.' + TamperBase64UrlMidChar(Parts[2]);
  JWT := TTokenJWT.Create(TamperedToken);
  Assert.IsFalse(JWT.VerifySignature,
    'Tampered JWT signature must fail signature verification');
end;

procedure UT_OAuthBase.TokenJWT_VerifySignature_UnknownKid;
var
  Parts: TArray<string>;
  HeaderJson: string;
  RealKid: string;
  TamperedToken: string;
  JWT: ITokenJWT;
begin
  Parts := fUser.Token.Split(['.']);
  Assert.AreEqual(NativeInt(3), NativeInt(Length(Parts)), 'JWT must have 3 parts');

  RealKid := fUser.TokenJWT.Header.JSON.GetValue('kid').Value;
  HeaderJson := DecodeBase64Url(Parts[0]);
  HeaderJson := HeaderJson.Replace(RealKid,
    '0000000000000000000000000000000000000000', [rfReplaceAll]);

  TamperedToken := EncodeBase64UrlNoPad(HeaderJson) + '.' + Parts[1] + '.' + Parts[2];
  JWT := TTokenJWT.Create(TamperedToken);
  Assert.WillRaise(
    procedure
    begin
      JWT.VerifySignature;
    end,
    ETokenJWT, 'Unknown kid should raise ETokenJWT');
end;

procedure UT_OAuthBase.TokenJWT_VerifyClaims_Valid;
var
  StandaloneJWT: ITokenJWT;
begin
  // Uses ProjectID automatically forwarded from IFirebaseConfiguration
  Assert.IsTrue(fUser.TokenJWT.VerifyClaims,
    'VerifyClaims with automatic ProjectID from IFirebaseConfiguration failed');
  Assert.IsTrue(fUser.TokenJWT.VerifySignature and fUser.TokenJWT.VerifyClaims,
    'Combined VerifySignature and VerifyClaims failed');

  // Standalone instance without ProjectID requires explicit parameter
  StandaloneJWT := TTokenJWT.Create(fUser.Token);
  Assert.WillRaise(
    procedure
    begin
      StandaloneJWT.VerifyClaims;
    end,
    ETokenJWT, 'VerifyClaims without any ProjectID should raise ETokenJWT');
  Assert.IsTrue(StandaloneJWT.VerifyClaims(cProjectID),
    'Standalone VerifyClaims(cProjectID) failed');
end;

procedure UT_OAuthBase.TokenJWT_VerifyClaims_WrongProjectID;
begin
  Assert.IsFalse(fUser.TokenJWT.VerifyClaims('wrong-project-id'),
    'VerifyClaims must fail when ProjectID does not match iss/aud');
end;

procedure UT_OAuthBase.TokenJWT_VerifyClaims_ExpiredToken;
var
  Parts: TArray<string>;
  PayloadJson: string;
  PayloadObj: TJSONObject;
  ExpiredToken: string;
  JWT: ITokenJWT;
begin
  Parts := fUser.Token.Split(['.']);
  Assert.AreEqual(NativeInt(3), NativeInt(Length(Parts)), 'JWT must have 3 parts');

  PayloadJson := DecodeBase64Url(Parts[1]);
  PayloadObj := TJSONObject.ParseJSONValue(PayloadJson) as TJSONObject;
  try
    PayloadObj.RemovePair('exp').Free;
    PayloadObj.AddPair('exp', TJSONNumber.Create(1600000000));
    ExpiredToken := Parts[0] + '.' + EncodeBase64UrlNoPad(PayloadObj.ToJSON) + '.' + Parts[2];
  finally
    PayloadObj.Free;
  end;

  JWT := TTokenJWT.Create(ExpiredToken, cProjectID);
  Assert.IsFalse(JWT.VerifyClaims, 'Expired token must fail VerifyClaims');
end;

procedure UT_OAuthBase.TokenJWT_VerifyClaims_WrongIssuer;
var
  Parts: TArray<string>;
  PayloadJson: string;
  PayloadObj: TJSONObject;
  WrongIssToken: string;
  JWT: ITokenJWT;
begin
  Parts := fUser.Token.Split(['.']);
  Assert.AreEqual(NativeInt(3), NativeInt(Length(Parts)), 'JWT must have 3 parts');

  PayloadJson := DecodeBase64Url(Parts[1]);
  PayloadObj := TJSONObject.ParseJSONValue(PayloadJson) as TJSONObject;
  try
    PayloadObj.RemovePair('iss').Free;
    PayloadObj.AddPair('iss', 'https://accounts.google.com');
    WrongIssToken := Parts[0] + '.' + EncodeBase64UrlNoPad(PayloadObj.ToJSON) + '.' + Parts[2];
  finally
    PayloadObj.Free;
  end;

  JWT := TTokenJWT.Create(WrongIssToken, cProjectID);
  Assert.IsFalse(JWT.VerifyClaims, 'Token with wrong issuer must fail VerifyClaims');
end;
{$ENDIF}

initialization
  TDUnitX.RegisterTestFixture(UT_OAuth);
  {$IF DEFINED(TOKENJWT) AND DEFINED(TOKENJWT_CRYPTOLIB)}
  TDUnitX.RegisterTestFixture(UT_OAuth_CryptoLib);
  {$ENDIF}
end.

