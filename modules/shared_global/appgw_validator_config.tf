locals {
  validator_environments = ["dev", "test", "prod"]

  validator_backend_pools = [
    for env in local.validator_environments : {
      name  = "validator-${env}-fe-pool"
      fqdns = env == "dev" ? (var.frontend_fqdn != "" ? [var.frontend_fqdn] : (var.container_app_environment_domain_dev != "" ? ["${var.frontend_app_name}-dev.${var.container_app_environment_domain_dev}"] : [])) : env == "test" ? (var.frontend_fqdn_test != "" ? [var.frontend_fqdn_test] : (var.container_app_environment_domain_test != "" ? ["${var.frontend_app_name}-test.${var.container_app_environment_domain_test}"] : [])) : (var.frontend_fqdn_prod != "" ? [var.frontend_fqdn_prod] : (var.container_app_environment_domain_prod != "" ? ["${var.frontend_app_name}-prod.${var.container_app_environment_domain_prod}"] : []))
    }
  ]

  validator_probes = [
    for env in local.validator_environments : {
      name                                      = "validator-${env}-fe-probe"
      protocol                                  = "Http"
      path                                      = "/validujeme"
      interval                                  = 30
      timeout                                   = 30
      unhealthy_threshold                       = 3
      pick_host_name_from_backend_http_settings = true
      match_status_codes                        = ["200-399"]
    }
  ]

  validator_backend_http_settings = [
    for env in local.validator_environments : {
      name                                = "validator-${env}-fe-http-settings"
      cookie_based_affinity               = "Disabled"
      port                                = 80
      protocol                            = "Http"
      request_timeout                     = 60
      probe_name                          = "validator-${env}-fe-probe"
      pick_host_name_from_backend_address = true
      path                                = null # the app expects the /validujeme prefix
    }
  ]

  validator_http_listeners = flatten([
    for env in local.validator_environments : [
      {
        name                           = "http-host-${env}-listener"
        frontend_ip_configuration_name = "appGwPublicFrontendIpIPv4"
        frontend_port_name             = "port_80"
        protocol                       = "Http"
        host_name                      = env == "dev" ? var.dev_hostname : env == "test" ? var.test_hostname : var.prod_hostname
        ssl_certificate_name           = null
        enabled                        = env == "dev" ? var.dev_hostname != "" : env == "test" ? var.test_hostname != "" : var.prod_hostname != ""
      },
      {
        name                           = "https-host-${env}-listener"
        frontend_ip_configuration_name = "appGwPublicFrontendIpIPv4"
        frontend_port_name             = "port_443"
        protocol                       = "Https"
        host_name                      = env == "dev" ? var.dev_hostname : env == "test" ? var.test_hostname : var.prod_hostname
        ssl_certificate_name           = "datagov-cz"
        enabled                        = env == "dev" ? var.dev_hostname != "" : env == "test" ? var.test_hostname != "" : var.prod_hostname != ""
      },
      {
        name                           = "http-host-${env}-listener-ipv6"
        frontend_ip_configuration_name = "appGwPublicFrontendIpIPv6"
        frontend_port_name             = "port_80"
        protocol                       = "Http"
        host_name                      = env == "dev" ? var.dev_hostname : env == "test" ? var.test_hostname : var.prod_hostname
        ssl_certificate_name           = null
        enabled                        = env == "dev" ? var.dev_hostname != "" : env == "test" ? var.test_hostname != "" : var.prod_hostname != ""
      },
      {
        name                           = "https-host-${env}-listener-ipv6"
        frontend_ip_configuration_name = "appGwPublicFrontendIpIPv6"
        frontend_port_name             = "port_443"
        protocol                       = "Https"
        host_name                      = env == "dev" ? var.dev_hostname : env == "test" ? var.test_hostname : var.prod_hostname
        ssl_certificate_name           = "datagov-cz"
        enabled                        = env == "dev" ? var.dev_hostname != "" : env == "test" ? var.test_hostname != "" : var.prod_hostname != ""
      }
    ]
  ])

  validator_http_listeners_enabled = [
    for listener in local.validator_http_listeners : listener if listener.enabled
  ]

  # The default must be a backend, not a redirect: App Gateway skips the WAF for redirected
  # requests, so unrouted paths would bypass BlockUnroutedPaths (waf_policy.tf).
  validator_url_path_maps = [
    for env in local.validator_environments : {
      name                                = "path-map-${env}"
      default_backend_address_pool_name   = "validator-${env}-fe-pool"
      default_backend_http_settings_name  = "validator-${env}-fe-http-settings"
      default_redirect_configuration_name = null
      path_rules = concat([
        {
          name                       = "frontend-rule-${env}"
          paths                      = ["/validujeme/*", "/validujeme"]
          backend_address_pool_name  = "validator-${env}-fe-pool"
          backend_http_settings_name = "validator-${env}-fe-http-settings"
        }
      ], try(local.tool_path_rules[env], []))
    }
  ]

  validator_request_routing_rules = flatten([
    for env in local.validator_environments : [
      {
        name               = "http-host-${env}-rule"
        rule_type          = "PathBasedRouting"
        http_listener_name = "http-host-${env}-listener"
        url_path_map_name  = "path-map-${env}"
        priority           = env == "dev" ? 150 : env == "test" ? 200 : 250
        enabled            = env == "dev" ? var.dev_hostname != "" : env == "test" ? var.test_hostname != "" : var.prod_hostname != ""
      },
      {
        name               = "https-host-${env}-rule"
        rule_type          = "PathBasedRouting"
        http_listener_name = "https-host-${env}-listener"
        url_path_map_name  = "path-map-${env}"
        priority           = env == "dev" ? 151 : env == "test" ? 201 : 251
        enabled            = env == "dev" ? var.dev_hostname != "" : env == "test" ? var.test_hostname != "" : var.prod_hostname != ""
      },
      {
        name               = "http-host-${env}-rule-ipv6"
        rule_type          = "PathBasedRouting"
        http_listener_name = "http-host-${env}-listener-ipv6"
        url_path_map_name  = "path-map-${env}"
        priority           = env == "dev" ? 152 : env == "test" ? 202 : 252
        enabled            = env == "dev" ? var.dev_hostname != "" : env == "test" ? var.test_hostname != "" : var.prod_hostname != ""
      },
      {
        name               = "https-host-${env}-rule-ipv6"
        rule_type          = "PathBasedRouting"
        http_listener_name = "https-host-${env}-listener-ipv6"
        url_path_map_name  = "path-map-${env}"
        priority           = env == "dev" ? 153 : env == "test" ? 203 : 253
        enabled            = env == "dev" ? var.dev_hostname != "" : env == "test" ? var.test_hostname != "" : var.prod_hostname != ""
      }
    ]
  ])

  validator_request_routing_rules_enabled = [
    for rule in local.validator_request_routing_rules : rule if rule.enabled
  ]
}

locals {
  dev_backend_pool_names = [
    "validator-dev-fe-pool",
    "tool-dev-fe-pool",
    "tool-dev-keycloak-pool",
    "tool-dev-be-pool",
  ]
}
