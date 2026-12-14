locals {
  firewalls = {
    for fw_key, fw in var.firewalls : fw_key => {
      project_id              = fw.project_id
      network                 = fw.network
      name                    = coalesce(fw.name, fw_key)
      description             = fw.description
      direction               = fw.direction
      priority                = fw.priority
      disabled                = fw.disabled
      source_ranges           = length(fw.source_ranges) > 0 ? fw.source_ranges : null
      destination_ranges      = length(fw.destination_ranges) > 0 ? fw.destination_ranges : null
      source_tags             = length(fw.source_tags) > 0 ? fw.source_tags : null
      source_service_accounts = length(fw.source_service_accounts) > 0 ? fw.source_service_accounts : null
      target_tags             = length(fw.target_tags) > 0 ? fw.target_tags : null
      target_service_accounts = length(fw.target_service_accounts) > 0 ? fw.target_service_accounts : null
      log_metadata            = fw.log_metadata
      allow                   = fw.allow
      deny                    = fw.deny
    }
  }
}
