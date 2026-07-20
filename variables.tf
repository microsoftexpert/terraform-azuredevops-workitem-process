###############################################################################
# tf_mod_azuredevops_workitem_process — variables
#
# Composite module. ORGANIZATION-scoped (inherited process customization).
# Primary resource: azuredevops_workitemtrackingprocess_process (`this`).
#
# NOTE ON SCOPE: this module is organization-scoped. None of the 15 resources in
# this family take a project_id — the inherited process is created at the org /
# collection level and later assigned to projects. The recurring parent
# reference here is `parent_process_type_id` (the system process to inherit
# from) on the keystone, and `process_id` (auto-wired from the keystone) on the
# project-customization children. Org-level children (`lists`,
# `field_definitions`) reference neither.
#
# Variable order (composite): name -> parent identity ref
# -> keystone optional config -> per-collection maps -> timeouts.
#
# INTRA-MODULE WIRING: child collections that reference a work item type,
# group, page, field, or picklist created INSIDE this module accept a
# `*_key` field naming the map key of the sibling resource. The module resolves
# it to the sibling's computed reference name / ID. Supply the explicit
# reference (`work_item_type_ref` / `work_item_type_id` / `group_id` / etc.)
# instead when targeting a pre-existing (system / inherited) element.
###############################################################################

variable "name" {
 description = "The name of the inherited process. Must be unique within the organization."
 type = string

 validation {
 condition = length(trimspace(var.name)) > 0
 error_message = "name must not be empty."
 }
}

variable "parent_process_type_id" {
 description = <<-EOT
 The ID of the SYSTEM process this inherited process derives from. IMMUTABLE —
 changing this forces destroy/recreate. Well-known system process IDs:
 Basic = "b8a3a935-7e91-48b8-a94c-606d37c3e9f2"
 Agile = "adcc42ab-9882-485e-a3ed-7678f01f66bc"
 Scrum = "6b724908-ef14-45cf-84f8-768b5384da45"
 CMMI = "27450541-8e31-4150-9947-dc59f998fc01"
 (Verify against your organization with the azuredevops_workitemtrackingprocess_processes
 data source — IDs can differ.)
 EOT
 type = string

 validation {
 condition = length(trimspace(var.parent_process_type_id)) > 0
 error_message = "parent_process_type_id must not be empty."
 }
}

variable "description" {
 description = "Optional description of the inherited process."
 type = string
 default = null
}

variable "reference_name" {
 description = <<-EOT
 Optional reference name for the process. When omitted, the server assigns a
 unique reference name. Computed when null.
 EOT
 type = string
 default = null
}

variable "is_enabled" {
 description = "Whether the process is enabled (selectable when creating projects). Default: true."
 type = bool
 default = true
}

variable "is_default" {
 description = <<-EOT
 Whether this process is the organization DEFAULT for new projects. Default:
 false (least surprise) — opt in explicitly to make this the org default.
 EOT
 type = bool
 default = false
}

###############################################################################
# Work item types (azuredevops_workitemtrackingprocess_workitemtype)
###############################################################################

variable "work_item_types" {
 description = <<-EOT
 Map of custom work item types created on the process, keyed by a stable
 caller-supplied string. The key is referenced by other collections via their
 `work_item_type_key` field to wire to this type's computed reference name.
 {
 "<key>" = {
 name = string # display name (required)
 color = optional(string) # hex code, e.g. "#009ccc" (provider default applies when null)
 icon = optional(string) # e.g. "icon_clipboard" (provider default applies when null)
 description = optional(string)
 is_enabled = optional(bool, true)
 parent_work_item_reference_name = optional(string) # reference name of the parent WIT; IMMUTABLE
 }
 }
 process_id is wired automatically from the keystone process.
 EOT
 type = map(object({
 name = string
 color = optional(string)
 icon = optional(string)
 description = optional(string)
 is_enabled = optional(bool, true)
 parent_work_item_reference_name = optional(string)
 }))
 default = {}
}

###############################################################################
# Organization-level field definitions (azuredevops_workitemtracking_field)
# Org-scoped: NO process_id. Add the field to a work item type via `fields`.
###############################################################################

variable "field_definitions" {
 description = <<-EOT
 Map of ORGANIZATION-level work item field definitions
 (azuredevops_workitemtracking_field), keyed by a stable caller-supplied
 string. The key is referenced by `fields[*].field_key` to add the field to a
 work item type. Org-scoped — no process_id.
 {
 "<key>" = {
 name = string # display name (required)
 reference_name = string # e.g. "Custom.MyField" (required, immutable)
 type = string # see valid values below (required, immutable)
 description = optional(string)
 usage = optional(string, "workItem") # none|workItem|workItemLink|tree|workItemTypeExtension (immutable)
 read_only = optional(bool, false)
 is_locked = optional(bool, false)
 picklist_id = optional(string) # explicit picklist (list) ID
 picklist_key = optional(string) # key into var.lists -> resolves to the created list ID
 is_picklist_suggested = optional(bool) # legacy/back-compat — leave unset; derived from picklist_id
 restore = optional(bool) # restore a soft-deleted field with this reference_name
 }
 }
 Valid `type`: string, integer, dateTime, plainText, html, treePath, history,
 double, guid, boolean, identity.
 Valid `usage`: none, workItem, workItemLink, tree, workItemTypeExtension.
 EOT
 type = map(object({
 name = string
 reference_name = string
 type = string
 description = optional(string)
 usage = optional(string, "workItem")
 read_only = optional(bool, false)
 is_locked = optional(bool, false)
 picklist_id = optional(string)
 picklist_key = optional(string)
 is_picklist_suggested = optional(bool)
 restore = optional(bool)
 }))
 default = {}

 validation {
 condition = alltrue([
 for f in values(var.field_definitions):
 contains(["string", "integer", "dateTime", "plainText", "html", "treePath", "history", "double", "guid", "boolean", "identity"], f.type)
 ])
 error_message = "field_definitions[*].type must be one of: string, integer, dateTime, plainText, html, treePath, history, double, guid, boolean, identity."
 }

 validation {
 condition = alltrue([
 for f in values(var.field_definitions):
 f.usage == null || contains(["none", "workItem", "workItemLink", "tree", "workItemTypeExtension"], f.usage)
 ])
 error_message = "field_definitions[*].usage must be one of: none, workItem, workItemLink, tree, workItemTypeExtension."
 }
}

###############################################################################
# Process fields — add a field to a work item type
# (azuredevops_workitemtrackingprocess_field)
###############################################################################

variable "fields" {
 description = <<-EOT
 Map of fields added to a work item type within the process
 (azuredevops_workitemtrackingprocess_field), keyed by a stable string.
 {
 "<key>" = {
 field_id = optional(string) # explicit field reference name (e.g. "System.Description")
 field_key = optional(string) # key into var.field_definitions -> resolves to its reference_name
 work_item_type_ref = optional(string) # explicit WIT reference name (system/inherited type)
 work_item_type_key = optional(string) # key into var.work_item_types -> resolves to created reference name
 default_value = optional(string)
 read_only = optional(bool, false)
 required = optional(bool, false)
 allow_groups = optional(bool) # identity fields only; write-only on the API
 }
 }
 Provide exactly one of field_id / field_key, and one of
 work_item_type_ref / work_item_type_key. process_id is wired automatically.
 EOT
 type = map(object({
 field_id = optional(string)
 field_key = optional(string)
 work_item_type_ref = optional(string)
 work_item_type_key = optional(string)
 default_value = optional(string)
 read_only = optional(bool, false)
 required = optional(bool, false)
 allow_groups = optional(bool)
 }))
 default = {}

 validation {
 condition = alltrue([
 for f in values(var.fields):
 (f.field_id != null) != (f.field_key != null)
 ])
 error_message = "fields[*]: provide exactly one of field_id or field_key."
 }

 validation {
 condition = alltrue([
 for f in values(var.fields):
 (f.work_item_type_ref != null) != (f.work_item_type_key != null)
 ])
 error_message = "fields[*]: provide exactly one of work_item_type_ref or work_item_type_key."
 }
}

###############################################################################
# Pages (azuredevops_workitemtrackingprocess_page)
###############################################################################

variable "pages" {
 description = <<-EOT
 Map of custom layout pages on a work item type's form
 (azuredevops_workitemtrackingprocess_page), keyed by a stable string.
 {
 "<key>" = {
 label = string # page tab label (required)
 work_item_type_id = optional(string) # explicit WIT reference name
 work_item_type_key = optional(string) # key into var.work_item_types
 order = optional(number) # tab order (computed when null)
 visible = optional(bool, true)
 }
 }
 Provide exactly one of work_item_type_id / work_item_type_key.
 EOT
 type = map(object({
 label = string
 work_item_type_id = optional(string)
 work_item_type_key = optional(string)
 order = optional(number)
 visible = optional(bool, true)
 }))
 default = {}

 validation {
 condition = alltrue([
 for p in values(var.pages):
 (p.work_item_type_id != null) != (p.work_item_type_key != null)
 ])
 error_message = "pages[*]: provide exactly one of work_item_type_id or work_item_type_key."
 }
}

###############################################################################
# Groups (azuredevops_workitemtrackingprocess_group) — with inline controls
###############################################################################

variable "groups" {
 description = <<-EOT
 Map of layout groups within a page section
 (azuredevops_workitemtrackingprocess_group), keyed by a stable string. The
 key is referenced by `controls[*].group_key` and
 `inherited_controls[*].group_key`.
 {
 "<key>" = {
 label = string # group label (required)
 section_id = string # target section ID (required)
 page_id = optional(string) # explicit page ID
 page_key = optional(string) # key into var.pages -> resolves to created page ID
 work_item_type_ref = optional(string) # explicit WIT reference name
 work_item_type_key = optional(string) # key into var.work_item_types
 order = optional(number)
 visible = optional(bool, true)
 controls = optional(list(object({ # inline controls (mutually exclusive with the `controls` variable for the same control)
 id = string # field reference name or contribution ID (required)
 label = optional(string)
 visible = optional(bool, true)
 read_only = optional(bool, false)
 metadata = optional(string)
 watermark = optional(string)
 is_contribution = optional(bool, false)
 })), [])
 }
 }
 Provide exactly one of page_id / page_key and one of
 work_item_type_ref / work_item_type_key.
 EOT
 type = map(object({
 label = string
 section_id = string
 page_id = optional(string)
 page_key = optional(string)
 work_item_type_ref = optional(string)
 work_item_type_key = optional(string)
 order = optional(number)
 visible = optional(bool, true)
 controls = optional(list(object({
 id = string
 label = optional(string)
 visible = optional(bool, true)
 read_only = optional(bool, false)
 metadata = optional(string)
 watermark = optional(string)
 is_contribution = optional(bool, false)
 })), [])
 }))
 default = {}

 validation {
 condition = alltrue([
 for g in values(var.groups):
 (g.page_id != null) != (g.page_key != null)
 ])
 error_message = "groups[*]: provide exactly one of page_id or page_key."
 }

 validation {
 condition = alltrue([
 for g in values(var.groups):
 (g.work_item_type_ref != null) != (g.work_item_type_key != null)
 ])
 error_message = "groups[*]: provide exactly one of work_item_type_ref or work_item_type_key."
 }
}

###############################################################################
# Controls (azuredevops_workitemtrackingprocess_control) — standalone
###############################################################################

variable "controls" {
 description = <<-EOT
 Map of standalone controls added to an existing group
 (azuredevops_workitemtrackingprocess_control), keyed by a stable string.
 {
 "<key>" = {
 control_id = string # field reference name / contribution ID (required)
 group_id = optional(string) # explicit group ID
 group_key = optional(string) # key into var.groups -> resolves to created group ID
 work_item_type_ref = optional(string) # explicit WIT reference name
 work_item_type_key = optional(string) # key into var.work_item_types
 label = optional(string)
 visible = optional(bool, true)
 read_only = optional(bool, false)
 metadata = optional(string)
 watermark = optional(string)
 is_contribution = optional(bool, false)
 order = optional(number)
 contribution = optional(object({ # extension (contribution) control configuration
 contribution_id = string
 height = optional(number)
 inputs = optional(map(string))
 show_on_deleted_work_item = optional(bool, false)
 }))
 }
 }
 Provide exactly one of group_id / group_key and one of
 work_item_type_ref / work_item_type_key.
 EOT
 type = map(object({
 control_id = string
 group_id = optional(string)
 group_key = optional(string)
 work_item_type_ref = optional(string)
 work_item_type_key = optional(string)
 label = optional(string)
 visible = optional(bool, true)
 read_only = optional(bool, false)
 metadata = optional(string)
 watermark = optional(string)
 is_contribution = optional(bool, false)
 order = optional(number)
 contribution = optional(object({
 contribution_id = string
 height = optional(number)
 inputs = optional(map(string))
 show_on_deleted_work_item = optional(bool, false)
 }))
 }))
 default = {}

 validation {
 condition = alltrue([
 for c in values(var.controls):
 (c.group_id != null) != (c.group_key != null)
 ])
 error_message = "controls[*]: provide exactly one of group_id or group_key."
 }

 validation {
 condition = alltrue([
 for c in values(var.controls):
 (c.work_item_type_ref != null) != (c.work_item_type_key != null)
 ])
 error_message = "controls[*]: provide exactly one of work_item_type_ref or work_item_type_key."
 }
}

###############################################################################
# Inherited layout overrides
###############################################################################

variable "inherited_controls" {
 description = <<-EOT
 Map of overrides applied to controls inherited from the parent process
 (azuredevops_workitemtrackingprocess_inherited_control), keyed by a stable
 string.
 {
 "<key>" = {
 control_id = string # inherited control ID to customize (required)
 group_id = optional(string) # explicit group ID
 group_key = optional(string) # key into var.groups
 work_item_type_id = optional(string) # explicit WIT reference name
 work_item_type_key = optional(string) # key into var.work_item_types
 label = optional(string)
 visible = optional(bool) # null leaves the inherited visibility unchanged
 }
 }
 Provide exactly one of group_id / group_key and one of
 work_item_type_id / work_item_type_key.
 EOT
 type = map(object({
 control_id = string
 group_id = optional(string)
 group_key = optional(string)
 work_item_type_id = optional(string)
 work_item_type_key = optional(string)
 label = optional(string)
 visible = optional(bool)
 }))
 default = {}

 validation {
 condition = alltrue([
 for c in values(var.inherited_controls):
 (c.group_id != null) != (c.group_key != null)
 ])
 error_message = "inherited_controls[*]: provide exactly one of group_id or group_key."
 }

 validation {
 condition = alltrue([
 for c in values(var.inherited_controls):
 (c.work_item_type_id != null) != (c.work_item_type_key != null)
 ])
 error_message = "inherited_controls[*]: provide exactly one of work_item_type_id or work_item_type_key."
 }
}

variable "inherited_pages" {
 description = <<-EOT
 Map of overrides applied to pages inherited from the parent process
 (azuredevops_workitemtrackingprocess_inherited_page), keyed by a stable
 string.
 {
 "<key>" = {
 page_id = string # inherited page ID to customize (required)
 label = string # new label (required)
 work_item_type_id = optional(string) # explicit WIT reference name
 work_item_type_key = optional(string) # key into var.work_item_types
 }
 }
 Provide exactly one of work_item_type_id / work_item_type_key.
 EOT
 type = map(object({
 page_id = string
 label = string
 work_item_type_id = optional(string)
 work_item_type_key = optional(string)
 }))
 default = {}

 validation {
 condition = alltrue([
 for p in values(var.inherited_pages):
 (p.work_item_type_id != null) != (p.work_item_type_key != null)
 ])
 error_message = "inherited_pages[*]: provide exactly one of work_item_type_id or work_item_type_key."
 }
}

variable "inherited_states" {
 description = <<-EOT
 Map of overrides applied to states inherited from the parent process
 (azuredevops_workitemtrackingprocess_inherited_state), keyed by a stable
 string. Use to hide/show inherited states.
 {
 "<key>" = {
 name = string # inherited state name (required)
 work_item_type_id = optional(string) # explicit WIT reference name
 work_item_type_key = optional(string) # key into var.work_item_types
 visible = optional(bool) # null leaves the inherited visibility unchanged
 }
 }
 Provide exactly one of work_item_type_id / work_item_type_key.
 EOT
 type = map(object({
 name = string
 work_item_type_id = optional(string)
 work_item_type_key = optional(string)
 visible = optional(bool)
 }))
 default = {}

 validation {
 condition = alltrue([
 for s in values(var.inherited_states):
 (s.work_item_type_id != null) != (s.work_item_type_key != null)
 ])
 error_message = "inherited_states[*]: provide exactly one of work_item_type_id or work_item_type_key."
 }
}

###############################################################################
# Custom states (azuredevops_workitemtrackingprocess_state)
###############################################################################

variable "states" {
 description = <<-EOT
 Map of custom states added to a work item type
 (azuredevops_workitemtrackingprocess_state), keyed by a stable string.
 {
 "<key>" = {
 name = string # state name (required)
 color = string # hex code, e.g. "#5688E0" (required)
 state_category = string # see valid values below (required)
 work_item_type_id = optional(string) # explicit WIT reference name
 work_item_type_key = optional(string) # key into var.work_item_types
 order = optional(number) # order within the category (computed when null)
 }
 }
 Valid `state_category`: Proposed, InProgress, Resolved, Completed, Removed.
 Provide exactly one of work_item_type_id / work_item_type_key.
 EOT
 type = map(object({
 name = string
 color = string
 state_category = string
 work_item_type_id = optional(string)
 work_item_type_key = optional(string)
 order = optional(number)
 }))
 default = {}

 validation {
 condition = alltrue([
 for s in values(var.states):
 contains(["Proposed", "InProgress", "Resolved", "Completed", "Removed"], s.state_category)
 ])
 error_message = "states[*].state_category must be one of: Proposed, InProgress, Resolved, Completed, Removed."
 }

 validation {
 condition = alltrue([
 for s in values(var.states):
 (s.work_item_type_id != null) != (s.work_item_type_key != null)
 ])
 error_message = "states[*]: provide exactly one of work_item_type_id or work_item_type_key."
 }
}

###############################################################################
# Rules (azuredevops_workitemtrackingprocess_rule)
###############################################################################

variable "rules" {
 description = <<-EOT
 Map of custom rules on a work item type
 (azuredevops_workitemtrackingprocess_rule), keyed by a stable string. Each
 rule requires at least one condition and one action.
 {
 "<key>" = {
 name = string
 work_item_type_id = optional(string) # explicit WIT reference name
 work_item_type_key = optional(string) # key into var.work_item_types
 is_enabled = optional(bool, true)
 conditions = list(object({
 condition_type = string # see valid values below
 field = optional(string) # field reference name (required for most types)
 value = optional(string)
 }))
 actions = list(object({
 action_type = string # see valid values below
 target_field = string # field reference name to act on
 value = optional(string)
 }))
 }
 }
 Valid `condition_type`: when, whenNot, whenChanged, whenNotChanged, whenWas,
 whenCurrentUserIsMemberOfGroup, whenCurrentUserIsNotMemberOfGroup.
 Valid `action_type`: makeRequired, makeReadOnly, setDefaultValue,
 setDefaultFromClock, setDefaultFromField, copyValue, copyFromClock,
 copyFromCurrentUser, copyFromField, setValueToEmpty, copyFromServerClock,
 copyFromServerCurrentUser, hideTargetField, disallowValue.
 Provide exactly one of work_item_type_id / work_item_type_key.
 EOT
 type = map(object({
 name = string
 work_item_type_id = optional(string)
 work_item_type_key = optional(string)
 is_enabled = optional(bool, true)
 conditions = list(object({
 condition_type = string
 field = optional(string)
 value = optional(string)
 }))
 actions = list(object({
 action_type = string
 target_field = string
 value = optional(string)
 }))
 }))
 default = {}

 validation {
 condition = alltrue([
 for r in values(var.rules): length(r.conditions) >= 1 && length(r.actions) >= 1
 ])
 error_message = "rules[*] must declare at least one condition and one action."
 }

 validation {
 condition = alltrue([
 for r in values(var.rules): alltrue([
 for c in r.conditions:
 contains(["when", "whenNot", "whenChanged", "whenNotChanged", "whenWas", "whenCurrentUserIsMemberOfGroup", "whenCurrentUserIsNotMemberOfGroup"], c.condition_type)
 ])
 ])
 error_message = "rules[*].conditions[*].condition_type must be one of: when, whenNot, whenChanged, whenNotChanged, whenWas, whenCurrentUserIsMemberOfGroup, whenCurrentUserIsNotMemberOfGroup."
 }

 validation {
 condition = alltrue([
 for r in values(var.rules): alltrue([
 for a in r.actions:
 contains(["makeRequired", "makeReadOnly", "setDefaultValue", "setDefaultFromClock", "setDefaultFromField", "copyValue", "copyFromClock", "copyFromCurrentUser", "copyFromField", "setValueToEmpty", "copyFromServerClock", "copyFromServerCurrentUser", "hideTargetField", "disallowValue"], a.action_type)
 ])
 ])
 error_message = "rules[*].actions[*].action_type is not a recognized rule action. See the variable description for valid values."
 }

 validation {
 condition = alltrue([
 for r in values(var.rules):
 (r.work_item_type_id != null) != (r.work_item_type_key != null)
 ])
 error_message = "rules[*]: provide exactly one of work_item_type_id or work_item_type_key."
 }
}

###############################################################################
# Picklists (azuredevops_workitemtrackingprocess_list) — organization-level
###############################################################################

variable "lists" {
 description = <<-EOT
 Map of ORGANIZATION-level picklists (azuredevops_workitemtrackingprocess_list),
 keyed by a stable string. Referenced by field_definitions[*].picklist_key.
 Org-scoped — no process_id.
 {
 "<key>" = {
 name = string # picklist name (required)
 items = list(string) # allowed values (required)
 type = optional(string, "string") # "string" or "integer"
 is_suggested = optional(bool, false) # allow values outside the defined list
 }
 }
 EOT
 type = map(object({
 name = string
 items = list(string)
 type = optional(string, "string")
 is_suggested = optional(bool, false)
 }))
 default = {}

 validation {
 condition = alltrue([
 for l in values(var.lists):
 l.type == null || contains(["string", "integer"], l.type)
 ])
 error_message = "lists[*].type must be one of: string, integer."
 }
}

###############################################################################
# System controls (azuredevops_workitemtrackingprocess_system_control)
###############################################################################

variable "system_controls" {
 description = <<-EOT
 Map of overrides applied to system controls on a work item type form
 (azuredevops_workitemtrackingprocess_system_control), keyed by a stable
 string. System controls are e.g. System.AreaPath, System.IterationPath,
 System.Reason.
 {
 "<key>" = {
 control_id = string # system control ID (required)
 work_item_type_id = optional(string) # explicit WIT reference name
 work_item_type_key = optional(string) # key into var.work_item_types
 label = optional(string)
 visible = optional(bool, true)
 }
 }
 Provide exactly one of work_item_type_id / work_item_type_key.
 EOT
 type = map(object({
 control_id = string
 work_item_type_id = optional(string)
 work_item_type_key = optional(string)
 label = optional(string)
 visible = optional(bool, true)
 }))
 default = {}

 validation {
 condition = alltrue([
 for c in values(var.system_controls):
 (c.work_item_type_id != null) != (c.work_item_type_key != null)
 ])
 error_message = "system_controls[*]: provide exactly one of work_item_type_id or work_item_type_key."
 }
}

###############################################################################
# Process permissions (azuredevops_workitemtrackingprocess_process_permissions)
###############################################################################

variable "permissions" {
 description = <<-EOT
 Map of process permission assignments
 (azuredevops_workitemtrackingprocess_process_permissions), keyed by a stable
 caller-supplied string (e.g. the group name). process_id is wired
 automatically.
 {
 "<key>" = {
 principal = string # group/user descriptor to assign (use a GROUP principal)
 permissions = map(string) # action => "allow" | "deny" | "notset"
 replace = optional(bool, true) # replace (true) or merge (false) existing permissions
 }
 }
 Valid permission actions:
 Inherited process: Edit, Delete, AdministerProcessPermissions
 System process: Create
 EOT
 type = map(object({
 principal = string
 permissions = map(string)
 replace = optional(bool, true)
 }))
 default = {}

 validation {
 condition = alltrue([
 for p in values(var.permissions): alltrue([
 for action in keys(p.permissions):
 contains(["Edit", "Delete", "AdministerProcessPermissions", "Create"], action)
 ])
 ])
 error_message = "permissions[*] action keys must be one of: Edit, Delete, AdministerProcessPermissions, Create."
 }

 validation {
 condition = alltrue([
 for p in values(var.permissions): alltrue([
 for v in values(p.permissions):
 contains(["allow", "deny", "notset"], lower(v))
 ])
 ])
 error_message = "permissions[*] values must be one of: allow, deny, notset (case-insensitive)."
 }
}

###############################################################################
# Timeouts (keystone process)
###############################################################################

variable "timeouts" {
 description = <<-EOT
 Optional Terraform operation timeouts for the keystone process resource.
 {
 create = optional(string) # default 10m
 read = optional(string) # default 5m
 update = optional(string) # default 10m
 delete = optional(string) # default 10m
 }
 EOT
 type = object({
 create = optional(string)
 read = optional(string)
 update = optional(string)
 delete = optional(string)
 })
 default = {}
}
