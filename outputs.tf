###############################################################################
# tf_mod_azuredevops_workitem_process — outputs
#
# Primary output is `id`; `process_id` is the resource-specific ID the rest of
# the suite wires on (e.g. tf_mod_azuredevops_project process assignment). Child
# collections expose name/ID maps so downstream callers (and a second apply that
# wires explicit references) can compose on the created elements.
#
# This module manages no secrets/tokens — there are no sensitive outputs.
###############################################################################

output "id" {
 description = "The ID of the inherited process (primary resource ID)."
 value = azuredevops_workitemtrackingprocess_process.this.id
}

output "process_id" {
 description = "The process ID — the resource-specific ID consumed by tf_mod_azuredevops_project (process assignment) and other library consumers."
 value = azuredevops_workitemtrackingprocess_process.this.id
}

output "name" {
 description = "The name of the inherited process."
 value = azuredevops_workitemtrackingprocess_process.this.name
}

output "reference_name" {
 description = "The reference name of the process (server-assigned when not supplied)."
 value = azuredevops_workitemtrackingprocess_process.this.reference_name
}

output "customization_type" {
 description = "The customization type of the process (e.g. inherited)."
 value = azuredevops_workitemtrackingprocess_process.this.customization_type
}

output "work_item_type_ids" {
 description = "Map of work_item_types key => work item type ID."
 value = { for k, v in azuredevops_workitemtrackingprocess_workitemtype.this: k => v.id }
}

output "work_item_type_reference_names" {
 description = "Map of work_item_types key => computed reference name (used to wire fields/states/rules in a second apply)."
 value = { for k, v in azuredevops_workitemtrackingprocess_workitemtype.this: k => v.reference_name }
}

output "field_definition_ids" {
 description = "Map of field_definitions key => org-level field ID (azuredevops_workitemtracking_field)."
 value = { for k, v in azuredevops_workitemtracking_field.this: k => v.id }
}

output "field_definition_reference_names" {
 description = "Map of field_definitions key => field reference name."
 value = { for k, v in azuredevops_workitemtracking_field.this: k => v.reference_name }
}

output "field_ids" {
 description = "Map of fields key => process field ID (azuredevops_workitemtrackingprocess_field)."
 value = { for k, v in azuredevops_workitemtrackingprocess_field.this: k => v.id }
}

output "list_ids" {
 description = "Map of lists key => picklist ID (azuredevops_workitemtrackingprocess_list)."
 value = { for k, v in azuredevops_workitemtrackingprocess_list.this: k => v.id }
}

output "page_ids" {
 description = "Map of pages key => layout page ID."
 value = { for k, v in azuredevops_workitemtrackingprocess_page.this: k => v.id }
}

output "group_ids" {
 description = "Map of groups key => layout group ID."
 value = { for k, v in azuredevops_workitemtrackingprocess_group.this: k => v.id }
}

output "control_ids" {
 description = "Map of controls key => layout control ID."
 value = { for k, v in azuredevops_workitemtrackingprocess_control.this: k => v.id }
}

output "inherited_control_ids" {
 description = "Map of inherited_controls key => inherited control override ID."
 value = { for k, v in azuredevops_workitemtrackingprocess_inherited_control.this: k => v.id }
}

output "inherited_page_ids" {
 description = "Map of inherited_pages key => inherited page override ID."
 value = { for k, v in azuredevops_workitemtrackingprocess_inherited_page.this: k => v.id }
}

output "inherited_state_ids" {
 description = "Map of inherited_states key => inherited state override ID."
 value = { for k, v in azuredevops_workitemtrackingprocess_inherited_state.this: k => v.id }
}

output "state_ids" {
 description = "Map of states key => custom state ID."
 value = { for k, v in azuredevops_workitemtrackingprocess_state.this: k => v.id }
}

output "rule_ids" {
 description = "Map of rules key => rule ID."
 value = { for k, v in azuredevops_workitemtrackingprocess_rule.this: k => v.id }
}

output "system_control_ids" {
 description = "Map of system_controls key => system control override ID."
 value = { for k, v in azuredevops_workitemtrackingprocess_system_control.this: k => v.id }
}

output "permission_ids" {
 description = "Map of permissions key => process permission assignment ID."
 value = { for k, v in azuredevops_workitemtrackingprocess_process_permissions.this: k => v.id }
}
