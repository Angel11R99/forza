# Pre-publication privacy and terms audit (#172)

Status: factual product audit, not legal advice or a publishable privacy policy.
Reviewed 2026-11-30. No legal terms, consent, Firebase behavior, or store
declarations were changed.

## Test-fixture update

On 2026-11-30, four ES/EN draft fixtures were added under
[`docs/legal/test-fixtures`](../legal/test-fixtures/README.md), using invented
identity/contact/jurisdiction values and the reserved `.invalid` domain. They
are explicitly non-effective and are not linked from the app or published.
They are for layout/content-flow testing only; the owner must replace all
fictional values and obtain legal/platform review before publication.

## What the repository currently does

- Firebase Authentication signs in with Google. `GoogleAccountAuthRepository`
  creates or updates `users/{uid}` with email, display name, photo URL,
  provider, and timestamps as part of account setup. Therefore, the claim that
  no account-related information is sent until a later sync toggle would be
  inaccurate; the person needs a clear notice before authentication.
- Upload of the personal backup is currently optional and off by default.
  `FirestoreBackupSyncService` uploads after a separate sync consent. Nutrition
  fields have their own consent and are filtered from an upload when disabled.
  Imported HealthKit/Health Connect records are outside this backup flow.
- The backup can include training plan and history, active workout, goals,
  measurements, app settings, and (when nutrition consent is enabled) nutrition
  profile, meal logs, hydration, private recipes, favorites, and review data.
- `Profile > Cloud sync` can delete the Firestore profile and snapshot while
  keeping local data and the Google account. This is not a full account deletion
  flow: the repository has no user-facing operation that deletes the Firebase
  Authentication account and all associated data together.
- Local JSON backup import/export remains available. Removing it before the
  cloud migration and recovery path are proven would remove the current
  portable recovery option.
- Repository configuration identifies Firebase project `forza-6cd98` and
  Firestore database region `us-east1`; this was read from project files, not
  independently verified in Firebase Console. No public terms/privacy URLs or
  legal controller identity are present in the repository inventory.

## Requirements to reconcile before publication

1. **Owner and applicable jurisdictions:** maintainer must provide the actual
   legal controller/service-provider identity, privacy contact, business
   address if required, and countries/markets in which the app is distributed.
   These facts cannot be inferred from a Firebase support email or repository
   owner name.
2. **Product state:** #171 proposes cloud-canonical automatic sync, but current
   code still has guest access and optional backup sync. Documents and consent
   UI must describe the released implementation until #171 is implemented and
   released. Do not describe the proposed architecture as already active.
3. **Location and processors:** Firestore is configured for `us-east1` in the
   repository, but Firebase's privacy documentation distinguishes a selected
   Firestore database location from global processing and notes Firebase
   Authentication runs from US data centers. Verify the deployed database,
   endpoints, terms and applicable transfer mechanisms before naming a data
   location or making transfer claims.
4. **Rights and deletion:** the app can delete a cloud snapshot, but currently
   does not delete the Auth account or provide a public account-deletion
   request URL. The complete process and retention exceptions need an owner and
   legal decision before publication and store declarations.
5. **Sensitive categories:** nutrition restrictions, meals, body measurements,
   and imported health records need distinct purpose/consent treatment. Current
   code has a nutrition backup consent; health records are excluded. Do not
   broaden the health transfer or characterize general sync consent as health
   authorization.
6. **Truthful claims:** statements about advertising, analytics, retention,
   encryption, security, processors, and deletion must be verified against the
   shipped app and provider configuration before inclusion. Do not promise
   end-to-end encryption, instant sync, unlimited retention, or a storage
   location based only on source configuration.
7. **Publication surfaces:** public stable HTTPS URLs, in-app access, and
   platform-store privacy/data-safety declarations need to agree with the
   released behavior. Legal review is still required for the countries
   supplied by the maintainer.

## Official references consulted

- [Apple App Review Guidelines, sections 5.1.1–5.1.2](https://developer.apple.com/app-store/review/guidelines/): in-app and store privacy-policy access, collected data and purposes, third parties, retention/deletion, consent and health-data constraints.
- [Apple account deletion requirement](https://developer.apple.com/help/app-review/guideline-reference/5-1-1-account-deletion/): apps supporting account creation must provide an in-app path to initiate deletion, subject to applicable retention requirements.
- [Google Play User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311): privacy-policy, consent, security and disclosure duties for personal/sensitive user data.
- [Google Play account deletion requirements](https://support.google.com/googleplay/android-developer/answer/13327111?hl=en-en): in-app account-deletion path and an external web resource when the requirement applies.
- [Firebase privacy and security](https://firebase.google.com/support/privacy): Firebase customer's controller/service-provider responsibilities and general data-location notes, including Firebase Authentication's US data centers.
- [Cloud Firestore locations](https://firebase.google.com/docs/firestore/locations): database location selection and location constraints.
- [Firestore regional endpoints](https://firebase.google.com/docs/firestore/regional-endpoints?hl=en): the default global endpoint may route a request through a server outside the database's configured region.

These sources describe platform/provider requirements and behavior. They do not
resolve FORZA's controller identity, jurisdiction, lawful bases, retention
periods, or legal compliance; qualified legal review is still required.
