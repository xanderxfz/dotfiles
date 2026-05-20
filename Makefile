DOTFILE_PACKAGES = root ssh vscode opencode crush zed pi

.PHONY: default
default: apply

.PHONY: install-ansible
install-ansible:
	python3 -m pip install --user ansible

.PHONY: apply
apply:
	./apply.sh

.PHONY: ansible
ansible:
	ansible-playbook playbooks/main.yml -i hosts

.PHONY: homebrew
homebrew:
	/bin/bash -c "$$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

.PHONY: dotfiles
dotfiles:
	stow --verbose --target $(HOME) --restow $(DOTFILE_PACKAGES)
