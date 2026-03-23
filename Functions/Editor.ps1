function Edit-Profile {
	nvim $PROFILE.AllUsersAllHosts
}

function Open-WslNvimCurrent {
	param([string]$Path = ".")
	wsl -d ubuntu -u root -- /opt/nvim//nvim $Path
}
