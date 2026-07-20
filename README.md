# 🔷 Azure DevOps **Work Item Process** Terraform Module

> **Provisions a complete Azure DevOps inherited process — work item types, org-level fields & picklists, form layout (pages / groups / controls), custom & inherited states, rules, system controls, and process permissions — behind one organization-scoped composite boundary over 15 `azuredevops_workitemtrackingprocess_*` / `azuredevops_workitemtracking_field` resources, with intra-module `*_key` wiring and a total `dynamic`-block renderer.** Built for azuredevops **v1.x**.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12-7B42BC)
![azuredevops](https://img.shields.io/badge/azuredevops-1.x-0078D4)
![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-composite-8957E5)
![Resources](https://img.shields.io/badge/resources-15-2E7D32)

---

## 🧩 Overview

This module creates and manages a complete Azure DevOps **inherited process** and every resource tightly coupled to customizing it:

- 🧬 **The process itself** (`azuredevops_workitemtrackingprocess_process.this`) — an inherited process derived from a system process (Basic / Agile / Scrum / CMMI).
- 🧱 **Custom work item types** — new WITs with colour, icon, and parent reference.
- 🏷️ **Fields, two ways** — **org-level field definitions** (`azuredevops_workitemtracking_field`) defined once per organization, then **added to a WIT** (`azuredevops_workitemtrackingprocess_field`).
- 📋 **Picklists** (`...list`) — organization-level pick lists referenced by field definitions.
- 🗂️ **Form layout** — **pages**, **groups** (with inline controls), and standalone **controls**, plus **system control** overrides.
- 🔁 **Inherited overrides** — relabel / hide controls, pages, and states inherited from the parent system process.
- 🚦 **Custom states** and **rules** (conditions → actions) to model your workflow.
- 👥 **Process permissions** (`...process_permissions`) — assign Edit / Delete / Administer to groups.

> 💡 **Why it matters:** A process is the *organization-wide* template that shapes how every project tracks work. Modeling it as typed, version-pinned IaC makes work-tracking customization reviewable, reproducible across collections, and safe — the type system rejects malformed fields, states, and rules at plan time, and the module wires the dozens of internal references for you.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits in the family

```mermaid
flowchart LR
 org["Azure DevOps Organization<br/>(provider: org URL + auth)"]
 wip["terraform-azuredevops-workitem-process<br/>(this module)"]
 project["terraform-azuredevops-project"]
 boards["terraform-azuredevops-boards"]
 workitem["terraform-azuredevops-workitem"]

 org -->|collection-level auth| wip
 wip -.->|process_id assigned at project create| project
 project -->|project_id| boards
 project -->|project_id| workitem

 style wip fill:#8957E5,color:#fff
 style org fill:#0078D4,color:#fff
```

Unlike most of the suite, this module is **organization-scoped** — it consumes **no `project_id`**. It is configured directly against the organization (org URL + auth) and emits a **`process_id`** that `terraform-azuredevops-project` consumes when a project is created or re-assigned to the process. Downstream, `terraform-azuredevops-boards` and `terraform-azuredevops-workitem` operate on projects that use the process.

---

## 🧬 What this module builds

```mermaid
flowchart TD
 process["azuredevops_workitemtrackingprocess_process.this<br/>(keystone)"]

 lists["...process_list.this<br/>for_each var.lists"]
 fielddef["...workitemtracking_field.this<br/>for_each var.field_definitions"]

 wit["...process_workitemtype.this<br/>for_each var.work_item_types"]

 field["...process_field.this<br/>for_each var.fields"]
 page["...process_page.this<br/>for_each var.pages"]
 group["...process_group.this<br/>for_each var.groups"]
 control["...process_control.this<br/>for_each var.controls"]
 syscontrol["...process_system_control.this<br/>for_each var.system_controls"]

 ictrl["...inherited_control.this<br/>for_each var.inherited_controls"]
 ipage["...inherited_page.this<br/>for_each var.inherited_pages"]
 istate["...inherited_state.this<br/>for_each var.inherited_states"]

 state["...process_state.this<br/>for_each var.states"]
 rule["...process_rule.this<br/>for_each var.rules"]

 perm["...process_permissions.this<br/>for_each var.permissions"]

 process -->|process_id| wit
 process -->|process_id| field
 process -->|process_id| page
 process -->|process_id| group
 process -->|process_id| control
 process -->|process_id| syscontrol
 process -->|process_id| ictrl
 process -->|process_id| ipage
 process -->|process_id| istate
 process -->|process_id| state
 process -->|process_id| rule
 process -->|process_id| perm

 lists -.->|picklist_id| fielddef
 fielddef -.->|field_id| field
 wit -.->|reference_name| field
 wit -.->|reference_name| page
 wit -.->|reference_name| state
 wit -.->|reference_name| rule
 page -.->|page_id| group
 group -.->|group_id| control

 style process fill:#8957E5,color:#fff
```

Solid edges are `process_id` auto-wiring from the keystone; dotted edges are **intra-module `*_key` resolution** (a child names a sibling's map key and the module resolves it to that sibling's computed ID / reference name).

**Resource inventory**

| Resource | Role | Cardinality |
|---|---|---|
| `azuredevops_workitemtrackingprocess_process.this` | **Primary (`this`)** — the inherited process | 1 |
| `azuredevops_workitemtrackingprocess_list.this` | Org-level picklists | `for_each` over `lists` |
| `azuredevops_workitemtracking_field.this` | Org-level field definitions | `for_each` over `field_definitions` |
| `azuredevops_workitemtrackingprocess_workitemtype.this` | Custom work item types | `for_each` over `work_item_types` |
| `azuredevops_workitemtrackingprocess_field.this` | Field added to a WIT | `for_each` over `fields` |
| `azuredevops_workitemtrackingprocess_page.this` | Layout pages | `for_each` over `pages` |
| `azuredevops_workitemtrackingprocess_group.this` | Layout groups (+ inline controls) | `for_each` over `groups` |
| `azuredevops_workitemtrackingprocess_control.this` | Standalone controls | `for_each` over `controls` |
| `azuredevops_workitemtrackingprocess_system_control.this` | System control overrides | `for_each` over `system_controls` |
| `azuredevops_workitemtrackingprocess_inherited_control.this` | Inherited control overrides | `for_each` over `inherited_controls` |
| `azuredevops_workitemtrackingprocess_inherited_page.this` | Inherited page overrides | `for_each` over `inherited_pages` |
| `azuredevops_workitemtrackingprocess_inherited_state.this` | Inherited state overrides | `for_each` over `inherited_states` |
| `azuredevops_workitemtrackingprocess_state.this` | Custom states | `for_each` over `states` |
| `azuredevops_workitemtrackingprocess_rule.this` | Rules (conditions → actions) | `for_each` over `rules` |
| `azuredevops_workitemtrackingprocess_process_permissions.this` | Process permission assignments | `for_each` over `permissions` |

---

## ✅ Provider / Versions

| Requirement | Version |
|---|---|
| Terraform | `>= 1.12.0` |
| `microsoft/azuredevops` | `>= 1.0, < 2.0` (current GA line v1.15.x) |

The module declares the provider **requirement** only — it configures **no** `provider {}` block. The root/spec configures the org URL + PAT or Azure AD service principal.

---

## 🔑 Required Azure DevOps Scopes / Auth

Process customization is gated by **collection-level (organization) security**, not project-level roles. The authoritative gate is the **`Process`** security namespace (ID `2dab47f9-bd70-49ed-9bd5-8eb051e59c02`) plus the **`Collection`** namespace for deleting org-level fields. The PAT scope carrying the underlying work-tracking REST APIs is **Work Items (Read, write, & manage)** (`vso.work_full`) — but the PAT scope alone is **not** sufficient; the identity must also hold the collection permission.

| Scope / Role | PAT scope | Service-principal / group role | Required for |
|---|---|---|---|
| **`Process: Create`** | Work Items (Read, write, & manage) | Project Collection Administrators, or explicit *Create process* | Creating the inherited process |
| **`Process: Edit`** | Work Items (Read, write, & manage) | Project Collection Administrators, or explicit *Edit process* | Customizing WITs / fields / layout / states / rules / picklists (all children) |
| **`Process: AdministerProcessPermissions`** | Work Items (Read, write, & manage) | Project Collection Administrators, or explicit *Administer process permissions* | Managing `permissions` (`...process_permissions`) |
| **`Process: Delete`** | Work Items (Read, write, & manage) | Project Collection Administrators, or explicit *Delete process* | Destroying the process |
| **`Collection: Delete field from organization`** (`DELETE_FIELD`) | Work Items (Read, write, & manage) | Project Collection Administrators | Destroying an org-level field (`field_definitions`) |

> ⚠️ This module operates at the **organization / Project Collection Administrator** tier. Every resource is collection-scoped — **no project-level role grants access.** Confirm the running identity is a member of **Project Collection Administrators** (or holds the explicit `Process` permissions above) before `apply`.

> ⚠️ The collection must be configured for the **Inheritance process model**. Collections on the on-premises XML process model cannot use these resources.

---

## 📁 Module Structure

```
terraform-azuredevops-workitem-process/
├── providers.tf # terraform + azuredevops provider pin (no provider {} block)
├── variables.tf # typed inputs: name, parent_process_type_id, 13 collection maps, timeouts
├── main.tf # azuredevops_workitemtrackingprocess_process.this + 14 for_each children
├── outputs.tf # id, process_id, name, reference_name, + child name/ID maps
├── SCOPE.md # cross-module contract + required scopes/auth
└── README.md # this file
```

---

## ⚙️ Quick Start

```hcl
module "agile_plus" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Agile+"
  parent_process_type_id = "adcc42ab-9882-485e-a3ed-7678f01f66bc" # system Agile

  # A custom work item type on the inherited process
  work_item_types = {
    "ticket" = {
      name        = "Ticket"
      icon        = "icon_clipboard"
      color       = "#009ccc"
      description = "Customer-reported ticket."
    }
  }
}
```

> ℹ️ This module takes **no `project_id`** — it is organization-scoped. Assign the resulting `process_id` to a project via `terraform-azuredevops-project`.

---

## 🔌 Cross-Module Contract

### Consumes

| Input | Type | Source |
|---|---|---|
| _(none)_ | — | **Organization-scoped** — configured via the provider (org URL + auth). No `project_id`. |
| `parent_process_type_id` | `string` | A **system process** ID (Basic / Agile / Scrum / CMMI). Look up with the `azuredevops_workitemtrackingprocess_processes` data source. |
| `permissions[*].principal` | `string` | `terraform-azuredevops-group` (group descriptor) |

### Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Primary resource ID (`azuredevops_workitemtrackingprocess_process`) | downstream references |
| `process_id` | Resource-specific ID for cross-module wiring | `terraform-azuredevops-project` (process assignment) |
| `name` | Process name | logging / audit |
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

> 🔒 This module manages **no secrets/tokens** — there are no sensitive outputs.

---

## 📚 Example Library

<details>
<summary><b>1 · Minimal — inherited process only</b></summary>

```hcl
module "process" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Agile"
  parent_process_type_id = "adcc42ab-9882-485e-a3ed-7678f01f66bc" # system Agile
}
```
</details>

<details>
<summary><b>2 · Custom work item type</b></summary>

```hcl
module "process" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Scrum+"
  parent_process_type_id = "6b724908-ef14-45cf-84f8-768b5384da45" # system Scrum

  work_item_types = {
    "incident" = {
      name        = "Incident"
      icon        = "icon_flame"
      color       = "#cc293d"
      description = "Production incident."
    }
  }
}
```
</details>

<details>
<summary><b>3 · Org-level picklist + field definition (wired by key)</b></summary>

```hcl
module "process" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Agile"
  parent_process_type_id = "adcc42ab-9882-485e-a3ed-7678f01f66bc"

  lists = {
    "severity" = {
      name  = "Severity"
      items = ["Sev1", "Sev2", "Sev3", "Sev4"]
      type  = "string"
    }
  }

  field_definitions = {
    "severity" = {
      name           = "Severity"
      reference_name = "Custom.Severity"
      type           = "string"
      picklist_key   = "severity" # resolves to the created list ID
    }
  }
}
```

> ℹ️ `picklist_key` references the `lists` map key — the module resolves it to the created picklist's ID, so you never thread the computed ID yourself.
</details>

<details>
<summary><b>4 · Add a field to a work item type</b></summary>

```hcl
module "process" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Agile"
  parent_process_type_id = "adcc42ab-9882-485e-a3ed-7678f01f66bc"

  field_definitions = {
    "customer" = {
      name           = "Customer"
      reference_name = "Custom.Customer"
      type           = "string"
    }
  }

  work_item_types = {
    "ticket" = { name = "Ticket" }
  }

  fields = {
    "ticket-customer" = {
      field_key          = "customer" # -> field_definitions["customer"].reference_name
      work_item_type_key = "ticket"   # -> work_item_types["ticket"].reference_name
      required           = true
    }
  }
}
```

> ℹ️ `field_key` + `work_item_type_key` wire the new field to the new WIT in a single apply — no manual reference-name threading.
</details>

<details>
<summary><b>5 · Add an existing system field to a system WIT (explicit refs)</b></summary>

```hcl
module "process" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Agile"
  parent_process_type_id = "adcc42ab-9882-485e-a3ed-7678f01f66bc"

  fields = {
    "bug-priority" = {
      field_id           = "Microsoft.VSTS.Common.Priority"   # explicit field reference name
      work_item_type_ref = "Microsoft.VSTS.WorkItemTypes.Bug" # explicit WIT reference name
      default_value      = "2"
    }
  }
}
```

> ℹ️ Use the explicit `field_id` / `work_item_type_ref` (not the `*_key`) when targeting **pre-existing** system / inherited elements.
</details>

<details>
<summary><b>6 · Custom workflow states</b></summary>

```hcl
module "process" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Agile"
  parent_process_type_id = "adcc42ab-9882-485e-a3ed-7678f01f66bc"

  work_item_types = { "ticket" = { name = "Ticket" } }

  states = {
    "triaged" = {
      name               = "Triaged"
      color              = "#5688E0"
      state_category     = "InProgress" # Proposed|InProgress|Resolved|Completed|Removed
      work_item_type_key = "ticket"
    }
  }
}
```
</details>

<details>
<summary><b>7 · Hide an inherited state</b></summary>

```hcl
module "process" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Agile"
  parent_process_type_id = "adcc42ab-9882-485e-a3ed-7678f01f66bc"

  inherited_states = {
    "hide-resolved-on-bug" = {
      name              = "Resolved"
      work_item_type_id = "Microsoft.VSTS.WorkItemTypes.Bug"
      visible           = false # leave null to keep the inherited visibility
    }
  }
}
```
</details>

<details>
<summary><b>8 · A rule (condition → action)</b></summary>

```hcl
module "process" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Agile"
  parent_process_type_id = "adcc42ab-9882-485e-a3ed-7678f01f66bc"

  rules = {
    "require-customer-when-active" = {
      name               = "Require Customer when Active"
      work_item_type_ref = "Microsoft.VSTS.WorkItemTypes.Bug"
      conditions = [
        { condition_type = "when", field = "System.State", value = "Active" }
      ]
      actions = [
        { action_type = "makeRequired", target_field = "Custom.Customer" }
      ]
    }
  }
}
```

> ℹ️ Each rule requires **at least one** `condition` and one `action`. Valid `condition_type` / `action_type` values are enforced by `validation {}` — see [Inputs](#-inputs).
</details>

<details>
<summary><b>9 · Layout — page + group with inline controls</b></summary>

```hcl
module "process" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Agile"
  parent_process_type_id = "adcc42ab-9882-485e-a3ed-7678f01f66bc"

  work_item_types = { "ticket" = { name = "Ticket" } }

  pages = {
    "details" = {
      label              = "Ticket Details"
      work_item_type_key = "ticket"
    }
  }

  groups = {
    "customer-info" = {
      label              = "Customer Info"
      page_key           = "details" # -> created page ID
      section_id         = "Section1"
      work_item_type_key = "ticket"
      controls = [
        { id = "Custom.Customer", label = "Customer" },
        { id = "Custom.Severity", label = "Severity" }
      ]
    }
  }
}
```

> ℹ️ HTML controls **must** be created with their group (inline `controls`). For all other controls you may use the standalone `controls` map against an existing/created `group_key`.
</details>

<details>
<summary><b>10 · System control override</b></summary>

```hcl
module "process" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Agile"
  parent_process_type_id = "adcc42ab-9882-485e-a3ed-7678f01f66bc"

  system_controls = {
    "hide-reason-on-bug" = {
      control_id        = "System.Reason"
      work_item_type_id = "Microsoft.VSTS.WorkItemTypes.Bug"
      visible           = false
    }
  }
}
```
</details>

<details>
<summary><b>11 · Extension (contribution) control</b></summary>

```hcl
module "process" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Agile"
  parent_process_type_id = "adcc42ab-9882-485e-a3ed-7678f01f66bc"

  controls = {
    "checklist" = {
      control_id         = "ms-devlabs.checklist.checklist-control-contribution"
      group_key          = "customer-info"
      work_item_type_key = "ticket"
      is_contribution    = true
      contribution = {
        contribution_id = "ms-devlabs.checklist.checklist-control-contribution"
        inputs          = { "ChecklistName" = "Acceptance" }
      }
    }
  }
}
```
</details>

<details>
<summary><b>12 · Process permissions for a group</b></summary>

```hcl
data "azuredevops_group" "process_admins" {
  name = "Process Admins" # org-level group
}

module "process" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Agile"
  parent_process_type_id = "adcc42ab-9882-485e-a3ed-7678f01f66bc"

  permissions = {
    "process-admins" = {
      principal = data.azuredevops_group.process_admins.id
      permissions = {
        "Edit"                         = "allow"
        "AdministerProcessPermissions" = "allow"
      }
    }
  }
}
```

> ℹ️ Valid actions: `Edit`, `Delete`, `AdministerProcessPermissions` (inherited process) and `Create` (system process). Values: `allow` / `deny` / `notset`.
</details>

<details>
<summary><b>13 · Custom operation timeouts</b></summary>

```hcl
module "process" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Agile"
  parent_process_type_id = "adcc42ab-9882-485e-a3ed-7678f01f66bc"

  timeouts = {
    create = "15m"
    delete = "15m"
  }
}
```

> ℹ️ `timeouts` applies to the **keystone process** only; children do not expose timeouts.
</details>

<details>
<summary><b>14 · Look up the parent system process by name</b></summary>

```hcl
data "azuredevops_workitemtrackingprocess_processes" "all" {}

locals {
  agile = one([
    for p in data.azuredevops_workitemtrackingprocess_processes.all.processes :
    p.id if p.name == "Agile"
  ])
}

module "process" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Agile"
  parent_process_type_id = local.agile
}
```

> ℹ️ System process IDs can differ per organization — resolving by name is more portable than a hard-coded GUID.
</details>

<details>
<summary><b>15 · End-to-end composition (mandatory finale)</b></summary>

```hcl
# 1) Resolve the parent system process by name (portable across orgs)
data "azuredevops_workitemtrackingprocess_processes" "all" {}
locals {
  agile_id = one([
    for p in data.azuredevops_workitemtrackingprocess_processes.all.processes :
    p.id if p.name == "Agile"
  ])
}

# 2) The inherited process: picklist + field + WIT + state + rule + layout + permissions
module "process" {
  source = "git::https://github.com/microsoftexpert/terraform-azuredevops-workitem-process?ref=v1.0.0"

  name                   = "Agile+"
  parent_process_type_id = local.agile_id
  description            = "Agile customized for work tracking."

  lists = {
    "severity" = { name = "Severity", items = ["Sev1", "Sev2", "Sev3"] }
  }

  field_definitions = {
    "severity" = { name = "Severity", reference_name = "Custom.Severity", type = "string", picklist_key = "severity" }
    "customer" = { name = "Customer", reference_name = "Custom.Customer", type = "string" }
  }

  work_item_types = {
    "ticket" = { name = "Ticket", icon = "icon_clipboard", color = "#009ccc" }
  }

  fields = {
    "ticket-severity" = { field_key = "severity", work_item_type_key = "ticket", required = true }
    "ticket-customer" = { field_key = "customer", work_item_type_key = "ticket" }
  }

  pages = {
    "details" = { label = "Ticket Details", work_item_type_key = "ticket" }
  }

  groups = {
    "info" = {
      label              = "Ticket Info"
      page_key           = "details"
      section_id         = "Section1"
      work_item_type_key = "ticket"
      controls           = [{ id = "Custom.Customer" }, { id = "Custom.Severity" }]
    }
  }

  states = {
    "triaged" = { name = "Triaged", color = "#5688E0", state_category = "InProgress", work_item_type_key = "ticket" }
  }

  rules = {
    "require-sev" = {
      name               = "Require Severity when Active"
      work_item_type_key = "ticket"
      conditions         = [{ condition_type = "when", field = "System.State", value = "Active" }]
      actions            = [{ action_type = "makeRequired", target_field = "Custom.Severity" }]
    }
  }

  permissions = {
    "process-admins" = {
      principal   = data.azuredevops_group.process_admins.id
      permissions = { "Edit" = "allow", "AdministerProcessPermissions" = "allow" }
    }
  }
}

# 3) A project created on the customized process
module "project" {
  source     = "git::https://github.com/microsoftexpert/terraform-azuredevops-project?ref=v1.0.0"
  name       = "Payments"
  process_id = module.process.process_id # cross-module wire-in
}

data "azuredevops_group" "process_admins" {
  name = "Process Admins"
}
```
</details>

---

## 📥 Inputs

<details>
<summary><b>Full input schemas</b></summary>

```hcl
# --- keystone ---
name                   = string # required — unique within the organization
parent_process_type_id = string # required — IMMUTABLE; system process ID (Basic/Agile/Scrum/CMMI)

description    = optional(string)      # default null
reference_name = optional(string)      # default null (server-assigned); IMMUTABLE
is_enabled     = optional(bool, true)  # process selectable for new projects
is_default     = optional(bool, false) # org default for new projects (opt-in)

# --- work item types ---
work_item_types = map(object({
  name                            = string
  color                           = optional(string) # e.g. "#009ccc"
  icon                            = optional(string) # e.g. "icon_clipboard"
  description                     = optional(string)
  is_enabled                      = optional(bool, true)
  parent_work_item_reference_name = optional(string) # IMMUTABLE
}))                                                  # default {}

# --- org-level field definitions (no process_id) ---
field_definitions = map(object({
  name                  = string
  reference_name        = string # IMMUTABLE
  type                  = string # IMMUTABLE; see valid values below
  description           = optional(string)
  usage                 = optional(string, "workItem") # IMMUTABLE
  read_only             = optional(bool, false)
  is_locked             = optional(bool, false)
  picklist_id           = optional(string)
  picklist_key          = optional(string) # -> lists[key].id
  is_picklist_suggested = optional(bool)
  restore               = optional(bool)
})) # default {}

# --- process fields (add field to a WIT) ---
fields = map(object({
  field_id           = optional(string) # explicit field reference name } exactly
  field_key          = optional(string) # -> field_definitions[key].ref } one
  work_item_type_ref = optional(string) # explicit WIT reference name } exactly
  work_item_type_key = optional(string) # -> work_item_types[key].ref } one
  default_value      = optional(string)
  read_only          = optional(bool, false)
  required           = optional(bool, false)
  allow_groups       = optional(bool) # identity fields only; WRITE-ONLY (no plan diff)
}))                                   # default {}

# --- pages / groups / controls / inherited overrides / states / rules / system controls ---
# (each is map(object(...)) with a *_key + explicit-ref pair; see variables.tf heredocs)

# --- org-level picklists (no process_id) ---
lists = map(object({
  name         = string
  items        = list(string)
  type         = optional(string, "string") # "string" | "integer"
  is_suggested = optional(bool, false)
})) # default {}

# --- process permissions ---
permissions = map(object({
  principal   = string      # group descriptor (org-level group)
  permissions = map(string) # action => "allow" | "deny" | "notset"
  replace     = optional(bool, true)
})) # default {}

timeouts = object({ # applied to the keystone process only
  create = optional(string)
  read   = optional(string)
  update = optional(string)
  delete = optional(string)
}) # default {}
```

**Validations enforced**
- `name` / `parent_process_type_id` non-empty.
- `field_definitions[*].type` ∈ `{string, integer, dateTime, plainText, html, treePath, history, double, guid, boolean, identity}`.
- `field_definitions[*].usage` ∈ `{none, workItem, workItemLink, tree, workItemTypeExtension}`.
- `states[*].state_category` ∈ `{Proposed, InProgress, Resolved, Completed, Removed}`.
- `rules[*].conditions[*].condition_type` ∈ `{when, whenNot, whenChanged, whenNotChanged, whenWas, whenCurrentUserIsMemberOfGroup, whenCurrentUserIsNotMemberOfGroup}`.
- `rules[*].actions[*].action_type` ∈ `{makeRequired, makeReadOnly, setDefaultValue, setDefaultFromClock, setDefaultFromField, copyValue, copyFromClock, copyFromCurrentUser, copyFromField, setValueToEmpty, copyFromServerClock, copyFromServerCurrentUser, hideTargetField, disallowValue}`.
- Each rule declares ≥1 condition and ≥1 action.
- `lists[*].type` ∈ `{string, integer}`.
- `permissions[*]` action **keys** ∈ `{Edit, Delete, AdministerProcessPermissions, Create}`; **values** ∈ `{allow, deny, notset}`.
- Every collection referencing a work item type / field / group / page enforces **exactly one of** the `*_key` or the explicit reference.
</details>

---

## 🧾 Outputs

| Output | Description | Sensitive |
|---|---|---|
| `id` | Primary resource ID (`azuredevops_workitemtrackingprocess_process`) | — |
| `process_id` | Resource-specific ID for cross-module wiring | — |
| `name` | Process name | — |
| `reference_name` | Process reference name (server-assigned when unset) | — |
| `customization_type` | Process customization type | — |
| `work_item_type_ids` / `work_item_type_reference_names` | Maps keyed by `work_item_types` key | — |
| `field_definition_ids` / `field_definition_reference_names` | Org-level field maps | — |
| `field_ids` | Process field IDs | — |
| `list_ids` | Picklist IDs | — |
| `page_ids` / `group_ids` / `control_ids` | Layout element IDs | — |
| `inherited_control_ids` / `inherited_page_ids` / `inherited_state_ids` | Inherited-override IDs | — |
| `state_ids` / `rule_ids` / `system_control_ids` | State/rule/system-control IDs | — |
| `permission_ids` | Process permission assignment IDs | — |

> 🔒 No secrets are managed by this module — there are **no sensitive outputs**.

---

## 🧠 Architecture Notes

- **Organization-scoped, not project-scoped.** Every resource in this family lives at the **collection** level — there is **no `project_id`** anywhere. A process is later *assigned* to projects (at create time, or via *Change process*). The keystone references `parent_process_type_id` (a system process); children reference `process_id`, auto-wired from the keystone.
- **Two org-level children carry no `process_id`.** `lists` (picklists) and `field_definitions` (`azuredevops_workitemtracking_field`) are **shared across processes** in the organization. Define a field once; add it per-WIT via `fields`.
- **Inherited vs. custom.** `inherited_control` / `inherited_page` / `inherited_state` only **override** (relabel / hide) elements inherited from the parent system process. `control` / `page` / `state` / `workitemtype` create **new** elements.
- **Intra-module `*_key` wiring.** Children resolve sibling references via `coalesce(try(local.<sibling>[key]...), explicit)` — pass a `*_key` for elements created in this module, or the explicit reference (`work_item_type_ref` / `work_item_type_id` / `group_id` / `page_id` / `field_id` / `picklist_id`) for pre-existing system/inherited elements. Per-collection *"exactly one of"* validations keep the renderer total.
- **Immutable (ForceNew) fields.** `parent_process_type_id`, `reference_name`; WIT `name` / `parent_work_item_reference_name`; field `reference_name` / `type` / `usage`; and the `process_id` / `work_item_type_id` references on every child force destroy/recreate when changed.
- **`allow_groups` is write-only.** On a process field it produces no plan diff (downstream-API limitation) — change another field alongside it to force an update.
- **Eventual consistency.** Reference names are server-assigned; process changes appear in projects only after a browser refresh. A transient read-after-write mismatch usually clears on the next plan.
- **Group/page extensions apply org-wide.** Extension group/page contributions automatically attach to all WITs (system and inherited); you can hide them per-WIT.

---

## 🧱 Design Principles

- **Type is the contract.** Deeply-typed `object` schemas, `optional` defaults, and `validation {}` blocks reject malformed input (bad field type, state category, rule action) at plan time.
- **Secure by default.** `is_default = false` (never silently become the org default); permissions are explicit, least-privilege opt-ins.
- **Total renderer.** `main.tf` is a pure projection — `dynamic` blocks for every optional/repeating block (`control`, `contribution`, `condition`, `action`, `timeouts`), `try(x, null)` on optional nested fields.
- **One keystone, typed children.** `this` is the process; 14 children fan out via `for_each` over `map(object(...))` — never `count`.
- **Composable in one apply.** `*_key` wiring resolves computed reference names internally, so a picklist → field → WIT → field-on-WIT → rule chain applies in a single run.

---

## 🚀 Runbook

```powershell
cd C:\GitHubCode\newazuredevopsmodules\terraform-azuredevops-workitem-process
terraform init -backend=false
terraform validate
terraform fmt -check
```

> ℹ️ `terraform plan` / `apply` require live organization credentials (org URL + PAT or Azure AD service principal) **with Project Collection Administrator rights**. The offline gate above is sufficient for structural correctness. Never test against the production org — use a dedicated non-production organization configured for the Inheritance process model.

---

## 🧪 Testing

- ✅ `terraform init -backend=false` — provider resolves against `microsoft/azuredevops >= 1.0, < 2.0`.
- ✅ `terraform validate` — **Success! The configuration is valid.**
- ✅ `terraform fmt -check` — no formatting differences.
- 🔁 Live apply against a non-production org with a Project Collection Administrator identity; confirm the process, WITs, fields, states, and rules land via **Organization settings → Process**.

---

## 💬 Example Output

```text
module.process.azuredevops_workitemtrackingprocess_process.this: Creation complete after 3s [id=8d6...]
module.process.azuredevops_workitemtrackingprocess_list.this["severity"]: Creation complete after 1s
module.process.azuredevops_workitemtracking_field.this["severity"]: Creation complete after 2s
module.process.azuredevops_workitemtrackingprocess_workitemtype.this["ticket"]: Creation complete after 2s
module.process.azuredevops_workitemtrackingprocess_field.this["ticket-severity"]: Creation complete after 1s
module.process.azuredevops_workitemtrackingprocess_rule.this["require-sev"]: Creation complete after 1s

Outputs:
process_id = "8d6..."
name = "Agile+"
work_item_type_reference_names = { "ticket" = "caseyAgile.Ticket" }
```

---

## 🔍 Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `403` / `TF401027` on process create | Identity lacks `Process: Create` or is not a Project Collection Administrator | Grant the collection permission in the [Required scopes](#-required-azure-devops-scopes--auth) table |
| `403` on any child resource | Missing `Process: Edit` at collection level | Grant *Edit process* / add to Project Collection Administrators |
| `403` only on `permissions` | Missing `Process: AdministerProcessPermissions` | Grant *Administer process permissions* |
| `Process model` / feature-not-available error | Collection uses the on-premises XML process model | This module requires the **Inheritance** process model |
| "exactly one of `work_item_type_key`/`work_item_type_ref`" plan error | Both or neither set on a child | Set exactly one per the variable contract |
| Field/WIT not found at apply | A `*_key` points to a map key that doesn't exist | Fix the key, or use the explicit reference for pre-existing elements |
| Process delete fails | Process is in use by a project | Re-assign affected projects to another process (*Change process*) first |
| Field delete fails / lingering field | Org field in use, or missing `Collection: Delete field from organization` | Remove the field from all processes; grant `DELETE_FIELD` |
| `allow_groups` change shows no diff | It is **write-only** on the downstream API | Change another field on the same resource to force the update |
| Customizations not visible in a project | Eventual consistency / browser cache | Refresh the browser; re-run `plan` — usually self-resolves |

---

## 🔗 Related Docs

- [About process customization and inherited processes](https://learn.microsoft.com/azure/devops/organizations/settings/work/inheritance-process-model)
- [Customize a project by using an inherited process](https://learn.microsoft.com/azure/devops/organizations/settings/work/customize-process)
- [Add custom rules to a work item type](https://learn.microsoft.com/azure/devops/organizations/settings/work/custom-rules)
- [Customize the workflow (states)](https://learn.microsoft.com/azure/devops/organizations/settings/work/customize-process-workflow)
- [Set work tracking permissions](https://learn.microsoft.com/azure/devops/organizations/security/set-permissions-access-work-tracking)
- [Security namespace & permission reference (Process)](https://learn.microsoft.com/azure/devops/organizations/security/namespace-reference)
- [Terraform — `azuredevops_workitemtrackingprocess_process`](https://registry.terraform.io/providers/microsoft/azuredevops/latest/docs/resources/workitemtrackingprocess_process)
- `SCOPE.md` — cross-module contract and required scopes/auth

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
