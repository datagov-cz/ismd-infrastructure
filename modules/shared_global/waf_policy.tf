# A RateLimitRule only blocks in Prevention mode, and mode is policy-wide, so it also
# puts the managed rules into blocking.

locals {
  keycloak_path_regex        = "^/+popisujeme/+auth([/?;%]|$)"
  keycloak_public_path_regex = "^/popisujeme/auth/(realms/ismd|resources)(/([^?.]|\\.[^?.])*\\.?)?(\\?|$)"

  keycloak_log_only_host_regex = "^(${join("|", [for h in var.keycloak_admin_log_only_hostnames : replace(lower(h), ".", "\\.")])})(:[0-9]+)?$"
  keycloak_admin_rules = concat(
    [
      { name = "BlockKeycloakNonPublicDirect", priority = 14, action = "Block", via_proxy = false },
      { name = "BlockKeycloakNonPublicViaProxy", priority = 17, action = "Block", via_proxy = true },
    ],
    length(var.keycloak_admin_log_only_hostnames) > 0 ? [
      { name = "LogKeycloakNonPublicDirect", priority = 11, action = "Log", via_proxy = false },
      { name = "LogKeycloakNonPublicViaProxy", priority = 19, action = "Log", via_proxy = true },
    ] : [],
  )
}

resource "azurerm_web_application_firewall_policy" "appgw" {
  name                = "ismd-waf-policy"
  resource_group_name = azurerm_resource_group.shared_global.name
  location            = azurerm_resource_group.shared_global.location

  policy_settings {
    enabled = true
    mode    = var.waf_mode

    # The app accepts uploads up to 10 MB.
    file_upload_limit_in_mb     = 15
    max_request_body_size_in_kb = 2000
  }

  # Grouped by ClientAddrXFFHeader because all traffic arrives via the client's nginx proxy
  # (one source IP); ClientAddr would throttle every user together. This trusts nginx to
  # overwrite X-Forwarded-For rather than append to a client-supplied value.
  custom_rules {
    name                 = "RateLimitPerClientIp"
    priority             = 10
    rule_type            = "RateLimitRule"
    action               = "Block"
    rate_limit_duration  = var.waf_rate_limit_duration
    rate_limit_threshold = var.waf_rate_limit_threshold
    group_rate_limit_by  = "ClientAddrXFFHeader"

    match_conditions {
      match_variables {
        variable_name = "RequestUri"
      }
      operator           = "Contains"
      negation_condition = false
      match_values       = ["/"]
    }
  }

  # The admin console's realm-settings PUTs trip DRS false positives (930120, 932130). The path
  # is gated by Keycloak admin auth. Priority 20 keeps rate limiting in front of the Allow.
  custom_rules {
    name      = "AllowKeycloakAdmin"
    priority  = 20
    rule_type = "MatchRule"
    action    = "Allow"

    match_conditions {
      match_variables {
        variable_name = "RequestUri"
      }
      operator           = "BeginsWith"
      negation_condition = false
      match_values       = ["/popisujeme/auth/admin/"]
    }
  }

  # Priority 15 keeps AllowKeycloakAdmin (20) from whitelisting a scanner. Only matches
  # self-identifying tools.
  custom_rules {
    name      = "BlockScannerUserAgents"
    priority  = 15
    rule_type = "MatchRule"
    action    = "Block"

    match_conditions {
      match_variables {
        variable_name = "RequestHeaders"
        selector      = "User-Agent"
      }
      operator           = "Contains"
      negation_condition = false
      transforms         = ["Lowercase"]
      match_values = [
        "feroxbuster",
        "libredtail",
        "nuclei",
        "sqlmap",
        "nikto",
        "dirbuster",
        "gobuster",
        "wpscan",
        "masscan",
        "zgrab",
      ]
    }
  }

  # Replaces the protection given up by the 942100 cookie exclusion in managed_rules. A positive
  # match on a forbidden character, so a request without the cookie never matches. Priority 18
  # keeps AllowKeycloakAdmin (20) from whitelisting a tampered cookie.
  custom_rules {
    name      = "BlockMalformedKeycloakSessionCookie"
    priority  = 18
    rule_type = "MatchRule"
    action    = "Block"

    match_conditions {
      match_variables {
        variable_name = "RequestCookies"
        selector      = "AUTH_SESSION_ID"
      }
      match_variables {
        variable_name = "RequestCookies"
        selector      = "AUTH_SESSION_ID_LEGACY"
      }
      operator           = "Regex"
      negation_condition = false
      match_values       = ["[^0-9A-Za-z._~-]"]
    }
  }

  # Only effective because the path maps default to a backend, not a redirect
  # (appgw_validator_config.tf). The exempt paths are the error page assets and the double-slash
  # forms the gateway collapses and routes.
  custom_rules {
    name      = "BlockUnroutedPaths"
    priority  = 16
    rule_type = "MatchRule"
    action    = "Block"

    match_conditions {
      match_variables {
        variable_name = "RequestUri"
      }
      operator           = "BeginsWith"
      negation_condition = true
      transforms         = ["Lowercase"]
      match_values = [
        "/validujeme",
        "/popisujeme",
        "//validujeme",
        "//popisujeme",
        "/errorpages/",
      ]
    }
  }

  dynamic "custom_rules" {
    for_each = local.keycloak_admin_rules
    content {
      name      = custom_rules.value.name
      priority  = custom_rules.value.priority
      rule_type = "MatchRule"
      action    = custom_rules.value.action

      match_conditions {
        match_variables {
          variable_name = "RequestUri"
        }
        operator           = "Regex"
        negation_condition = false
        transforms         = ["UrlDecode", "Lowercase"]
        match_values       = [local.keycloak_path_regex]
      }

      match_conditions {
        match_variables {
          variable_name = "RequestUri"
        }
        operator           = "Regex"
        negation_condition = true
        transforms         = ["UrlDecode", "Lowercase"]
        match_values       = [local.keycloak_public_path_regex]
      }

      dynamic "match_conditions" {
        for_each = length(var.keycloak_admin_log_only_hostnames) > 0 ? [1] : []
        content {
          match_variables {
            variable_name = "RequestHeaders"
            selector      = "Host"
          }
          operator           = "Regex"
          negation_condition = custom_rules.value.action == "Block"
          transforms         = ["Lowercase"]
          match_values       = [local.keycloak_log_only_host_regex]
        }
      }

      match_conditions {
        match_variables {
          variable_name = "RemoteAddr"
        }
        operator           = "IPMatch"
        negation_condition = !custom_rules.value.via_proxy
        match_values       = custom_rules.value.via_proxy ? var.trusted_proxy_ips : concat(var.keycloak_admin_ips, var.trusted_proxy_ips)
      }

      dynamic "match_conditions" {
        for_each = custom_rules.value.via_proxy ? [1] : []
        content {
          match_variables {
            variable_name = "RequestHeaders"
            selector      = "X-Forwarded-For"
          }
          operator           = "Regex"
          negation_condition = true
          match_values       = [for ip in var.keycloak_admin_ips : "(^|[, ])${replace(ip, ".", "\\.")}$"]
        }
      }
    }
  }

  managed_rules {
    # DRS 942100 (libinjection) fires on the random value of Keycloak's session cookies and blocks
    # logins. The exclusion skips only the cookie value for that one rule.
    dynamic "exclusion" {
      for_each = ["AUTH_SESSION_ID", "AUTH_SESSION_ID_LEGACY"]

      content {
        match_variable          = "RequestCookieValues"
        selector                = exclusion.value
        selector_match_operator = "Equals"

        excluded_rule_set {
          type    = "Microsoft_DefaultRuleSet"
          version = "2.2"

          rule_group {
            rule_group_name = "SQLI"
            excluded_rules  = ["942100"]
          }
        }
      }
    }

    managed_rule_set {
      type    = "Microsoft_DefaultRuleSet"
      version = "2.2"

      # DRS 2.2 ships RFI 931100 and 931130 disabled. They are enabled in Log mode only because
      # they match any URL-like parameter containing an IP literal.
      rule_group_override {
        rule_group_name = "RFI"

        rule {
          id      = "931100"
          enabled = true
          action  = "Log"
        }

        rule {
          id      = "931130"
          enabled = true
          action  = "Log"
        }
      }
    }

    # The 1.0 defaults Block BadBots 100100/100200 and Allow GoodBots 200100 (which skips DRS);
    # all three are overridden to Log.
    managed_rule_set {
      type    = "Microsoft_BotManagerRuleSet"
      version = "1.0"

      rule_group_override {
        rule_group_name = "BadBots"

        rule {
          id      = "100100"
          enabled = true
          action  = "Log"
        }

        rule {
          id      = "100200"
          enabled = true
          action  = "Log"
        }
      }

      rule_group_override {
        rule_group_name = "GoodBots"

        rule {
          id      = "200100"
          enabled = true
          action  = "Log"
        }
      }
    }
  }

  tags = {
    environment = "shared"
  }
}
