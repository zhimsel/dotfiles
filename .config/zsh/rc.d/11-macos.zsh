[[ $OSTYPE == darwin* ]] || return 0

# The default of 256 open files is too low for Terraform and language servers
ulimit -n 1024

# Without this, macOS kills Python programs that fork after using a system
# framework (Ansible, multiprocessing)
export OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES
