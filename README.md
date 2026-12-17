# SnapFill

Application iOS native SwiftUI qui **pré-remplit entièrement** le formulaire
de restauration de Snapflamme de Snapchat et **soumet réellement la demande**.

## Ce que fait SnapFill

- **Pré-remplissage complet** depuis un profil configuré dans l'app :
  e-mail de contact, pseudo Snapchat, e-mail du compte, numéro mobile,
  description du ticket.
- **Seuls deux champs restent libres** : le type de conversation
  (ami·e ou groupe) et le nom de l'ami·e / du groupe — pré-remplissables
  depuis la liste des pseudos enregistrés.
- **Multi-profils** : créer, éditer, supprimer, choisir le profil actif
  (stockage local, les profils survivent aux mises à jour).
- **Soumission réelle** : Snapchat ne traite un ticket que si le payload
  contient un `g-recaptcha-response` VALIDE. Ce token ne peut être généré
  que par le JavaScript reCAPTCHA dans un navigateur sur la vraie page :
  SnapFill affiche donc une WebView **visible** chargée de la vraie page
  `help.snapchat.com` (origine valide), exécute `grecaptcha.execute`,
  puis envoie le ticket via l'**API JSON Zendesk** avec TOUTES les valeurs
  pré-remplies. Zéro saisie manuelle, zéro service payant.

## Points techniques (leçons intégrées)

| Sujet | Règle |
|---|---|
| `ticket_form_id` | À l'INTÉRIEUR de `request` (comme le formulaire web) |
| `g-recaptcha-response` | Toujours présent, avec un token VALIDE (sinon Snapchat ignore le ticket) |
| Sujet du ticket | Exactement « Snapstreaks Restore » |
| CSRF | `GET /api/v2/users/me.json` → `user.authenticity_token` |
| Token reCAPTCHA | WKWebView VISIBLE sur la VRAIE page (about:blank → token refusé) |
| WebView invisible | Interdit : taille .zero / hors hiérarchie → token invalide |

## Formulaire cible

`https://help.snapchat.com/hc/fr-fr/requests/new?co=true&ticket_form_id=149423`

## Build

```bash
xcodegen generate
xcodebuild -project snapfill.xcodeproj -scheme snapfill -configuration Release \
  -sdk iphoneos -destination "generic/platform=iOS" \
  -archivePath app.xcarchive archive \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""
```

Le workflow GitHub Actions construit l'IPA non signée à chaque déclenchement
manuel, **auto-bump** la version, publie la release. Installation :
SideStore / LiveContainer / FlareStore / TrollStore.

## Licence

MIT.
