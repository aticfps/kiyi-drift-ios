extends RefCounted
# Which time the land is built for: 0 as it stands seven years after, 1 before anything
# happened (life/once.gd). Everything that shows neglect asks here. Changed only by
# world/genesis.gd, while no thread asks about the land.
static var whole:=0.
