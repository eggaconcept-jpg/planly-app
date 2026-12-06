# Account and data deletion policy — Planly (draft)

**Controller/operator:** Toma Adina, individual operator, Bucharest, Romania (postal code 042046).  
**Privacy contact:** adinatoma365@gmail.com

## Requesting deletion
A signed-in user can request deletion from the Account area in the Planly app. The request is authenticated and sent to Planly's server. Users may also contact the privacy email above if they cannot access their account.

## What deletion currently does
The account deletion endpoint removes the authenticated user's Supabase Auth account. The app also clears the Planly task database stored locally on the device on which the request is made.

## Important current limitation
The current task planner stores tasks in a local SQLite database. It is not yet fully connected to the shared Supabase workspace/task tables. Therefore, deletion from one device cannot currently locate or erase local copies stored on other devices, nor can this draft promise deletion of data in shared workspaces or third-party backups. Before commercial launch, all personal-data stores, workspace ownership, shared content, logs, backups and processor retention must be mapped and a complete deletion workflow implemented and tested.

## Retention and legal exceptions
Some information may need to be retained where required by law or to establish, exercise or defend legal claims. Any such retention must be limited, documented and disclosed in the final policy.

**Draft status:** This is an implementation note, not a complete legal policy or a legal-compliance certification. Complete and review it against the actual data flows before publication.
