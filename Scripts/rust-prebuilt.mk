# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY

PKG_SOURCE:=
PKG_SOURCE_URL:=

define Host/Prepare
endef

define Host/Configure
endef

define Host/Compile
	"$(CI_RUST_ROOT)/bin/rustc" --version
endef

define Host/Install
	$(INSTALL_DIR) $(STAGING_DIR)/host/bin
	$(foreach tool,cargo rustc rustdoc,ln -sfn "$(CI_RUST_ROOT)/bin/$(tool)" "$(STAGING_DIR)/host/bin/$(tool)";)
endef

define Host/Uninstall
	rm -f $(addprefix $(STAGING_DIR)/host/bin/,cargo rustc rustdoc)
endef
