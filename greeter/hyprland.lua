hl.config({
	input = {
		kb_layout = "se",
		sensitivity = 0.6,
	},
	misc = {
		disable_hyprland_logo = true,
		disable_splash_rendering = true,
	},
	animations = {
		enabled = false,
	},
})

hl.on("hyprland.start", function()
	hl.exec_cmd([[sh -c "qs -p /etc/greetd/quickshell/greeter.qml; hyprctl dispatch 'hl.dsp.exit()'"]])
end)
