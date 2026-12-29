# This repo's functions, plus those other home-manager layers add
# (dotfiles.zsh.functions, outside this live tree).
fpath=("${ZSH_CONFIG_DIR}/functions" "${ZSH_DATA_DIR}/functions" $fpath)

for function in ${ZSH_CONFIG_DIR}/functions/* ${ZSH_DATA_DIR}/functions/*(N); do
  autoload $function
done
