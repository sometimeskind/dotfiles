DOTFILES := $(shell pwd)
TARGET   := $(HOME)
STOW     := stow --dir=$(DOTFILES) --target=$(TARGET)

# All top-level dirs are stow packages, except scripts/
PACKAGES := $(filter-out scripts,$(patsubst %/,%,$(wildcard */)))
# Packages whose target dirs hold machine-local runtime state (herdr skills,
# Antigravity auth/mcp_config): never fold them into the dotfiles checkout.
NO_FOLD_PACKAGES := agents gemini

.PHONY: stow unstow restow help

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*##' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*##"}; {printf "  %-10s %s\n", $$1, $$2}'

stow: ## Stow all packages, or one: make stow PKG=music
	@set -e; for p in $(or $(PKG),$(PACKAGES)); do \
	  case " $(NO_FOLD_PACKAGES) " in *" $$p "*) flag=--no-folding ;; *) flag= ;; esac; \
	  $(STOW) $$flag "$$p"; \
	done

unstow: ## Unstow all packages, or one: make unstow PKG=music
	$(STOW) -D $(or $(PKG),$(PACKAGES))

restow: ## Restow all packages, or one: make restow PKG=music
	@set -e; for p in $(or $(PKG),$(PACKAGES)); do \
	  case " $(NO_FOLD_PACKAGES) " in *" $$p "*) flag=--no-folding ;; *) flag= ;; esac; \
	  $(STOW) -R $$flag "$$p"; \
	done
