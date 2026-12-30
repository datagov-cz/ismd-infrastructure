# This resource owns the whole profile: an attribute left out here is removed from the realm.
# Every attribute restates the Keycloak 24 defaults except email.required and email's user permissions.

resource "keycloak_realm_user_profile" "this" {
  count = var.manage_user_profile ? 1 : 0

  realm_id = keycloak_realm.ismd.id

  attribute {
    name         = "username"
    display_name = "$${username}"

    validator {
      name   = "length"
      config = { min = "3", max = "255" }
    }
    validator {
      name = "username-prohibited-characters"
    }
    validator {
      name = "up-username-not-idn-homograph"
    }

    # Read-only for users: federated usernames derive from the IdP subject and the backend keys users on them.
    permissions {
      view = ["admin", "user"]
      edit = ["admin"]
    }
  }

  attribute {
    name               = "email"
    display_name       = "$${email}"
    required_for_roles = var.user_profile_email_required ? ["user"] : []

    validator {
      name = "email"
    }
    validator {
      name   = "length"
      config = { max = "255" }
    }

    # Admin-only, so it cannot be combined with user_profile_email_required: users could never fill it.
    permissions {
      view = ["admin"]
      edit = ["admin"]
    }
  }

  attribute {
    name               = "firstName"
    display_name       = "$${firstName}"
    required_for_roles = var.user_profile_names_required ? ["user"] : []

    validator {
      name   = "length"
      config = { max = "255" }
    }
    validator {
      name = "person-name-prohibited-characters"
    }

    permissions {
      view = ["admin", "user"]
      edit = ["admin", "user"]
    }
  }

  attribute {
    name               = "lastName"
    display_name       = "$${lastName}"
    required_for_roles = var.user_profile_names_required ? ["user"] : []

    validator {
      name   = "length"
      config = { max = "255" }
    }
    validator {
      name = "person-name-prohibited-characters"
    }

    permissions {
      view = ["admin", "user"]
      edit = ["admin", "user"]
    }
  }

  group {
    name                = "user-metadata"
    display_header      = "User metadata"
    display_description = "Attributes, which refer to user metadata"
  }
}
