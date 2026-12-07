# Worklio Privacy Policy
**Working version 0.4 — technical and legal review draft; do not publish until the marked items are completed.**  
**Controller:** Toma Adina, an individual. The geographic contact address must be completed before public distribution.  
**Privacy contact:** adinatoma365@gmail.com  
**Effective date:** [complete before publication]

## 1. Controller
The controller is Toma Adina, an individual. A geographic address where the controller can be contacted must be added before publication. An email address does not automatically replace all legally required identity and contact details. Do not publish this draft while those fields are incomplete.

## 2. About Worklio
Worklio is a free task-planning and shared-project app. The described version does not require an account or an email address for core features. No subscriptions or in-app payments are configured in this version.

## 3. Data processed
### Data stored locally
Depending on use, the local database stores projects, project names, tasks, descriptions, dates, categories, priorities, recurrence settings, participant display names, and task creator/completion attribution. App settings and preferences may also be stored locally.

### Data transmitted when the entire workspace is shared
Collaboration uses an invitation code/link and a TLS-protected WebSocket connection (WSS) to Cloudflare Workers/Durable Objects. When workspace sharing is enabled, the app sends snapshots of personal tasks and all projects through the relay, including names, dates, categories, priorities, recurrence settings, completion states, assignments and technical identifiers. Subsequent edits and deletions are synchronized between connected devices. Anyone holding the invitation link can view, add, edit and delete content across the entire workspace. This version must not be described as WebRTC or end-to-end encrypted: the relay processes messages to forward them. TLS protects transport between the client and the service; it does not establish that the infrastructure provider cannot access message contents while processing them.

The infrastructure provider may process technical data such as IP address, connection information, timestamps, room/invitation identifier and traffic metadata. The exact logging, retention and provider access configuration must be checked against the deployed Worker and Cloudflare account settings before publication.

### Advertising
The app code includes Google Mobile Ads SDK and loads an advertising banner on Android. Depending on SDK configuration, device settings and available consent choices, Google and its partners may process advertising or app identifiers, IP address, device information, diagnostics, ad interactions and data needed to deliver or measure ads. Details and partners may vary. Do not describe ads as non-personalized unless that setting is configured and verified.

**Important:** before distribution in the EEA/EU, configure and test the Google UMP consent message in the AdMob account (UMP integration is included in the app code), including a way to change or withdraw choices where required. Accepting the Terms is not consent to personalized advertising.

### Notifications
Reminders are scheduled locally on the device. Verify operating-system permissions; do not imply that a cloud push-notification provider is used unless one is actually added.

## 4. Purposes and legal bases
- Providing requested local planning features and storing tasks/projects: performance of the requested service, GDPR Article 6(1)(b), where applicable.
- Transmitting updates for shared projects: providing the requested collaboration feature; the precise legal basis must be validated and explained to participants.
- Security, abuse prevention and technical operation: legitimate interests under Article 6(1)(f), only after documenting the balancing test.
- Advertising and advertising identifiers: the required legal basis and consent depend on the ad type, SDK and jurisdiction. Do not enable personalized advertising in the EEA before the required consent mechanism is implemented.
These are working proposals and must be confirmed for each actual data flow.

## 5. Recipients and providers
- **Cloudflare:** relay infrastructure for shared projects. Project messages are transmitted through the service for forwarding to participants; verify the contract, GDPR roles, region, subprocessors, logs and retention.
- **Google Mobile Ads / Google:** Android banner delivery and related SDK functions. Review applicable Google documentation and configure consent and Google Play disclosures correctly.
We do not claim that providers receive no project or device data. Update this list if additional SDKs or providers are introduced.

## 6. Storage and retention
Project data remains on a device until the user deletes it or clears/uninstalls the app. Other participants may hold independent copies; deleting data on one device does not delete copies on other devices.
During collaboration, content is transmitted through the relay. The duration for which Cloudflare retains messages or technical logs must be confirmed from the Worker/Durable Objects implementation and account settings; no exact period is stated until verified. Advertising SDK data is subject to provider settings and policies.
The described version has no central Worklio account that allows remote deletion of every participant's copy.

## 7. International transfers
Providers may process data outside the European Economic Area. Before launch, verify actual processing locations, applicable transfer mechanisms (such as adequacy decisions or Standard Contractual Clauses), and current provider documentation. Do not assume all data remains in Romania or the EU.

## 8. Data subject rights
Subject to GDPR conditions and limitations, individuals may request access, rectification, erasure, restriction, portability, or object to processing based on legitimate interests. Requests: **adinatoma365@gmail.com**. The controller may request reasonable information to verify identity.
For local data, users can delete projects or app data from their own devices. For copies held by other participants, those participants must be contacted; the controller cannot automatically erase data from their devices. Individuals may also complain to ANSPDCP (www.dataprotection.ro) or their competent supervisory authority.

## 9. Invitation links and user responsibilities
An invitation link/code acts as an access key. Anyone who receives it may try to join the project while it is available. Share it only with authorized people and avoid entering sensitive information, passwords, financial details or special-category data (such as health, religious or political information).

## 10. Children
The minimum age and rules for minors must be set before publication, taking account of the intended audience, Romanian law and app-store rules. Do not collect children's data through advertising or other SDKs without the required assessment and safeguards.

## 11. Security and incidents
Technical measures include local storage and WSS connections. These do not eliminate all risks. The controller must document provider-account access, secret management, updates, incident response and GDPR notifications where applicable.

## 12. Changes and contact
This notice will be updated when features, SDKs, providers or purposes change. Contact: **adinatoma365@gmail.com**.

## 13. Required checks before publication
- complete the controller's full legal name, geographic address and effective date;
- inspect the deployed Worker/Durable Objects and confirm exactly what messages are processed, whether persistence exists, logs and retention periods;
- verify Cloudflare and Google contracts, GDPR roles, subprocessors and transfers;
- publish and test the Google UMP consent message in the AdMob account (UMP integration is included in the app code);
- confirm personalized/non-personalized ad settings and update Google Play Data safety disclosures;
- set the minimum age, retention and internal GDPR request/incident procedures;
- verify notifications, Android/iOS permissions and any additional SDK;
- obtain legal review before public distribution.
