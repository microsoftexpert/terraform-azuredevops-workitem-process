# SCOPE — `terraform-azuredevops-workitem-process`

> **Module type:** `composite`  ·  **Provider:** `microsoft/azuredevops` (`>= 1.0, < 2.0`)  ·  **Scope:** organization-scoped

Inherited-process customization: process, work item types, fields, layout (pages/groups/controls), states, rules, picklists, and process permissions. Org-scoped. The largest composite (15 resources).

---

## In-scope resources

Primary resource (`this`): **`azuredevops_workitemtrackingprocess_process`**. Tightly-coupled children are managed via `for_each` over `map(object(...))`.

- `azuredevops_workitemtrackingprocess_process`  ← primary `this`
- `azuredevops_workitemtrackingprocess_workitemtype`
- `azuredevops_workitemtrackingprocess_field`
- `azuredevops_workitemtrackingprocess_group`
- `azuredevops_workitemtrackingprocess_page`
- `azuredevops_workitemtrackingprocess_control`
- `azuredevops_workitemtrackingprocess_inherited_control`
- `azuredevops_workitemtrackingprocess_inherited_page`
- `azuredevops_workitemtrackingprocess_inherited_state`
- `azuredevops_workitemtrackingprocess_state`
- `azuredevops_workitemtrackingprocess_rule`
- `azuredevops_workitemtrackingprocess_list`
- `azuredevops_workitemtrackingprocess_system_control`
- `azuredevops_workitemtrackingprocess_process_permissions`
- `azuredevops_workitemtracking_field`

## Out-of-scope resources (consumed by ID)

- None — this module is self-contained for its resource family (org-scoped or no cross-module refs).

## Consumes

| Input | Type | Source module |
|---|---|---|
| _(none)_ | — | Organization-scoped; configured via the provider (org URL + auth). |

## Required Azure DevOps scopes / auth

Process customization is gated by **collection-level (organization) security**, not
project-level roles. The authoritative gate is the **`Process`** security namespace
(ID `2dab47f9-bd70-49ed-9bd5-8eb051e59c02`) plus the **`Collection`** namespace for
deleting org-level fields. The PAT scope that carries the underlying work-tracking REST
APIs is **Work Items (Read, write, & manage)** (`vso.work_full`) — but holding the PAT
scope alone is insufficient; the identity must also hold the collection permission below.

| Capability | Collection permission (the real gate) | PAT scope | Service-principal / group role |
|---|---|---|---|
| Create the inherited process (`workitemtrackingprocess_process`) | `Process: Create` | Work Items (Read, write, & manage) | Project Collection Administrators, or explicit **Create process** |
| Customize WITs / fields / layout / states / rules / picklists (all children) | `Process: Edit` | Work Items (Read, write, & manage) | Project Collection Administrators, or explicit **Edit process** |
| Manage process permissions (`workitemtrackingprocess_process_permissions`) | `Process: AdministerProcessPermissions` | Work Items (Read, write, & manage) | Project Collection Administrators, or explicit **Administer process permissions** |
| Delete the process | `Process: Delete` | Work Items (Read, write, & manage) | Project Collection Administrators, or explicit **Delete process** |
| Delete an org-level field (`workitemtracking_field` destroy) | `Collection: Delete field from organization` (`DELETE_FIELD`) | Work Items (Read, write, & manage) | Project Collection Administrators |

> ⚠️ This module operates at the **organization / Project Collection Administrator** tier.
> Every resource here is collection-scoped — **no project-level role grants access**.
> Confirm the running identity is a member of **Project Collection Administrators** (or has
> the explicit `Process` permissions above) before `apply`.
> ⚠️ The collection must be configured for the **Inheritance process model**. Collections on
> the on-premises XML process model cannot use these resources.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Primary resource ID (`azuredevops_workitemtrackingprocess_process`) | downstream module references |
| `process_id` | Resource-specific ID for cross-module wiring | terraform-azuredevops-project (work_item_template / process) |
| `name` | Resource name | logging / audit |
| `reference_name` | Process reference name (server-assigned when unset) | scripts / data-source lookups |
| `customization_type` | Process customization type (e.g. inherited) | audit |
| `work_item_type_ids` / `work_item_type_reference_names` | Maps keyed by `work_item_types` key | second-apply wiring of fields/states/rules |
| `field_definition_ids` / `field_definition_reference_names` | Org-level field maps | wiring `fields[*].field_*` |
| `field_ids` | Process field IDs | audit |
| `list_ids` | Picklist IDs | wiring `field_definitions[*].picklist_*` |
| `page_ids` / `group_ids` / `control_ids` | Layout element IDs | wiring controls to groups/pages |
| `inherited_control_ids` / `inherited_page_ids` / `inherited_state_ids` | Inherited-override IDs | audit |
| `state_ids` / `rule_ids` / `system_control_ids` | State/rule/system-control IDs | audit |
| `permission_ids` | Process permission assignment IDs | audit |

> No secrets/tokens are managed by this module — there are no sensitive outputs.

## Provider gotchas

- **ORGANIZATION-scoped** (inherited process), later assigned to projects — no `project_id` on any resource in this family.
- **Largest composite (15 resources):** process + work item types + fields (org + process) + layout (pages/groups/controls) + states + rules + picklists + system controls + permissions.
- **Inherited vs. custom layout resources.** `inherited_control` / `inherited_page` / `inherited_state` only **override** (relabel / hide) elements inherited from the parent system process. `control` / `page` / `state` / `workitemtype` create **new** elements.
- **Two org-level children carry no `process_id`:** `azuredevops_workitemtrackingprocess_list` (picklists) and `azuredevops_workitemtracking_field` (field definitions) are shared across processes.
- **Field reuse:** `workitemtrackingprocess_field` adds an existing field (by reference name) to a WIT; `workitemtracking_field` defines the org-level field. Define once, add per WIT.
- **Immutable (ForceNew) fields** — changing forces destroy/recreate: keystone `parent_process_type_id` / `reference_name`; WIT `name` / `parent_work_item_reference_name`; field `reference_name` / `type` / `usage`; and the `process_id` / `work_item_type_id` references on every child.
- **`allow_groups` on a process field is write-only** (downstream-API limitation): it produces no plan diff. Change another field alongside it to force an update.
- **Eventual consistency:** reference names are server-assigned; process changes appear in projects only after a browser refresh. A transient read-after-write mismatch usually clears on the next plan.
- **Deleting a process in use by a project fails** — reassign projects to another process (Change process) first.
- **Deleting a custom field** requires the collection `Delete field from organization` permission and the field must not be in use by any process.
- Requires **collection-level** process administration rights and the **Inheritance process model**.

## Design decisions

- Keystone azuredevops_workitemtrackingprocess_process.this; all layout/field/state/rule resources are children of the inherited process.
- Largest composite; kept whole because process customization is one atomic design unit. A future split of the layout sub-resources is possible if it grows unwieldy.
- **No `project_id` anywhere.** Verified against the provider schema: all 15 resources are organization-scoped and reference either `parent_process_type_id` (keystone) or `process_id` (children, auto-wired from the keystone). Two children (`lists`, `field_definitions`) are org-level and reference neither.
- **Intra-module wiring via `*_key` fields.** Children that reference a sibling work item type, page, group, field definition, or picklist accept a `*_key` naming the sibling's map key; `main.tf` resolves it to the sibling's computed reference name / ID via `coalesce(try(local.<sibling>[key]...), explicit)`. Supply the explicit reference (`work_item_type_ref`/`work_item_type_id`/`group_id`/`page_id`/`field_id`/`picklist_id`) instead when targeting a pre-existing system/inherited element. Per-collection "exactly one of" validations keep the renderer total.
- Single `timeouts` variable applied to the keystone only (matching house style); children do not expose timeouts.

---

> Regenerate the RAG index after editing this file: `ingest_internal_standards_azuredevops.py`.
