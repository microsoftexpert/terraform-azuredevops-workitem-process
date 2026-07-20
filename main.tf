###############################################################################
# tf_mod_azuredevops_workitem_process — main
#
# ORGANIZATION-scoped inherited-process customization. The largest composite in
# the suite (15 resources).
#
# Keystone: azuredevops_workitemtrackingprocess_process.this
# Children (for_each over map(object(...)) — no count):
# work item types, fields (process + org-level), pages, groups, controls,
# inherited control/page/state overrides, states, rules, picklists, system
# controls, and process permissions.
#
# INTRA-MODULE WIRING: children resolve sibling references via `*_key` fields
# against the created sibling resources (locals below), falling back to the
# explicit reference when the key is null. coalesce(try(...), explicit) is total:
# the per-collection "exactly one of" validations guarantee one side is set.
###############################################################################

locals {
 # Sibling lookups used to resolve `*_key` references to computed IDs / names.
 wit = azuredevops_workitemtrackingprocess_workitemtype.this
 pages = azuredevops_workitemtrackingprocess_page.this
 groups = azuredevops_workitemtrackingprocess_group.this
 lists = azuredevops_workitemtrackingprocess_list.this
 field_defs = azuredevops_workitemtracking_field.this
}

###############################################################################
# Keystone — inherited process
###############################################################################

resource "azuredevops_workitemtrackingprocess_process" "this" {
 name = var.name
 parent_process_type_id = var.parent_process_type_id
 description = var.description
 reference_name = var.reference_name
 is_enabled = var.is_enabled
 is_default = var.is_default

 dynamic "timeouts" {
 for_each = length([for v in values(var.timeouts): v if v != null]) > 0 ? [var.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 read = try(timeouts.value.read, null)
 update = try(timeouts.value.update, null)
 delete = try(timeouts.value.delete, null)
 }
 }
}

###############################################################################
# Organization-level resources (no process_id)
###############################################################################

# Picklists — created first; referenced by field definitions.
resource "azuredevops_workitemtrackingprocess_list" "this" {
 for_each = var.lists

 name = each.value.name
 items = each.value.items
 type = each.value.type
 is_suggested = each.value.is_suggested
}

# Org-level field definitions — referenced by process fields.
resource "azuredevops_workitemtracking_field" "this" {
 for_each = var.field_definitions

 name = each.value.name
 reference_name = each.value.reference_name
 type = each.value.type
 description = each.value.description
 usage = each.value.usage
 read_only = each.value.read_only
 is_locked = each.value.is_locked

 # Optional picklist link — resolve `picklist_key` to a created list ID, else
 # use the explicit picklist_id. Both null => null (no picklist).
 picklist_id = try(coalesce(try(local.lists[each.value.picklist_key].id, null), each.value.picklist_id), null)
 is_picklist_suggested = each.value.is_picklist_suggested
 restore = each.value.restore
}

###############################################################################
# Work item types
###############################################################################

resource "azuredevops_workitemtrackingprocess_workitemtype" "this" {
 for_each = var.work_item_types

 process_id = azuredevops_workitemtrackingprocess_process.this.id
 name = each.value.name
 color = each.value.color
 icon = each.value.icon
 description = each.value.description
 is_enabled = each.value.is_enabled
 parent_work_item_reference_name = each.value.parent_work_item_reference_name
}

###############################################################################
# Process fields — add a field to a work item type
###############################################################################

resource "azuredevops_workitemtrackingprocess_field" "this" {
 for_each = var.fields

 process_id = azuredevops_workitemtrackingprocess_process.this.id
 work_item_type_id = coalesce(try(local.wit[each.value.work_item_type_key].reference_name, null), each.value.work_item_type_ref)
 field_id = coalesce(try(local.field_defs[each.value.field_key].reference_name, null), each.value.field_id)

 default_value = each.value.default_value
 read_only = each.value.read_only
 required = each.value.required
 allow_groups = each.value.allow_groups
}

###############################################################################
# Layout — pages, groups (with inline controls), standalone controls
###############################################################################

resource "azuredevops_workitemtrackingprocess_page" "this" {
 for_each = var.pages

 process_id = azuredevops_workitemtrackingprocess_process.this.id
 work_item_type_id = coalesce(try(local.wit[each.value.work_item_type_key].reference_name, null), each.value.work_item_type_id)
 label = each.value.label
 order = each.value.order
 visible = each.value.visible
}

resource "azuredevops_workitemtrackingprocess_group" "this" {
 for_each = var.groups

 process_id = azuredevops_workitemtrackingprocess_process.this.id
 work_item_type_reference_name = coalesce(try(local.wit[each.value.work_item_type_key].reference_name, null), each.value.work_item_type_ref)
 page_id = coalesce(try(local.pages[each.value.page_key].id, null), each.value.page_id)
 section_id = each.value.section_id
 label = each.value.label
 order = each.value.order
 visible = each.value.visible

 dynamic "control" {
 for_each = each.value.controls
 content {
 id = control.value.id
 label = try(control.value.label, null)
 visible = try(control.value.visible, true)
 read_only = try(control.value.read_only, false)
 metadata = try(control.value.metadata, null)
 watermark = try(control.value.watermark, null)
 is_contribution = try(control.value.is_contribution, false)
 }
 }
}

resource "azuredevops_workitemtrackingprocess_control" "this" {
 for_each = var.controls

 process_id = azuredevops_workitemtrackingprocess_process.this.id
 work_item_type_reference_name = coalesce(try(local.wit[each.value.work_item_type_key].reference_name, null), each.value.work_item_type_ref)
 group_id = coalesce(try(local.groups[each.value.group_key].id, null), each.value.group_id)
 control_id = each.value.control_id
 label = each.value.label
 visible = each.value.visible
 read_only = each.value.read_only
 metadata = each.value.metadata
 watermark = each.value.watermark
 is_contribution = each.value.is_contribution
 order = each.value.order

 dynamic "contribution" {
 for_each = each.value.contribution != null ? [each.value.contribution]: []
 content {
 contribution_id = contribution.value.contribution_id
 height = try(contribution.value.height, null)
 inputs = try(contribution.value.inputs, null)
 show_on_deleted_work_item = try(contribution.value.show_on_deleted_work_item, false)
 }
 }
}

###############################################################################
# Inherited layout overrides
###############################################################################

resource "azuredevops_workitemtrackingprocess_inherited_control" "this" {
 for_each = var.inherited_controls

 process_id = azuredevops_workitemtrackingprocess_process.this.id
 work_item_type_id = coalesce(try(local.wit[each.value.work_item_type_key].reference_name, null), each.value.work_item_type_id)
 group_id = coalesce(try(local.groups[each.value.group_key].id, null), each.value.group_id)
 control_id = each.value.control_id
 label = each.value.label
 visible = each.value.visible
}

resource "azuredevops_workitemtrackingprocess_inherited_page" "this" {
 for_each = var.inherited_pages

 process_id = azuredevops_workitemtrackingprocess_process.this.id
 work_item_type_id = coalesce(try(local.wit[each.value.work_item_type_key].reference_name, null), each.value.work_item_type_id)
 page_id = each.value.page_id
 label = each.value.label
}

resource "azuredevops_workitemtrackingprocess_inherited_state" "this" {
 for_each = var.inherited_states

 process_id = azuredevops_workitemtrackingprocess_process.this.id
 work_item_type_id = coalesce(try(local.wit[each.value.work_item_type_key].reference_name, null), each.value.work_item_type_id)
 name = each.value.name
 visible = each.value.visible
}

###############################################################################
# Custom states
###############################################################################

resource "azuredevops_workitemtrackingprocess_state" "this" {
 for_each = var.states

 process_id = azuredevops_workitemtrackingprocess_process.this.id
 work_item_type_id = coalesce(try(local.wit[each.value.work_item_type_key].reference_name, null), each.value.work_item_type_id)
 name = each.value.name
 color = each.value.color
 state_category = each.value.state_category
 order = each.value.order
}

###############################################################################
# Rules
###############################################################################

resource "azuredevops_workitemtrackingprocess_rule" "this" {
 for_each = var.rules

 process_id = azuredevops_workitemtrackingprocess_process.this.id
 work_item_type_id = coalesce(try(local.wit[each.value.work_item_type_key].reference_name, null), each.value.work_item_type_id)
 name = each.value.name
 is_enabled = each.value.is_enabled

 dynamic "condition" {
 for_each = each.value.conditions
 content {
 condition_type = condition.value.condition_type
 field = try(condition.value.field, null)
 value = try(condition.value.value, null)
 }
 }

 dynamic "action" {
 for_each = each.value.actions
 content {
 action_type = action.value.action_type
 target_field = action.value.target_field
 value = try(action.value.value, null)
 }
 }
}

###############################################################################
# System controls
###############################################################################

resource "azuredevops_workitemtrackingprocess_system_control" "this" {
 for_each = var.system_controls

 process_id = azuredevops_workitemtrackingprocess_process.this.id
 work_item_type_id = coalesce(try(local.wit[each.value.work_item_type_key].reference_name, null), each.value.work_item_type_id)
 control_id = each.value.control_id
 label = each.value.label
 visible = each.value.visible
}

###############################################################################
# Process permissions
###############################################################################

resource "azuredevops_workitemtrackingprocess_process_permissions" "this" {
 for_each = var.permissions

 process_id = azuredevops_workitemtrackingprocess_process.this.id
 principal = each.value.principal
 permissions = each.value.permissions
 replace = each.value.replace
}
