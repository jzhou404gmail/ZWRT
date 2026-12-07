
module("luci.controller.gecoosac", package.seeall)

function index()
	if not nixio.fs.access("/etc/config/gecoosac") then
		return
	end
	local page
	page = entry({"admin", "services", "gecoosac"}, cbi("gecoosac"), _("Gecoos AC"), 100)
	page.dependent = true
	page = entry({"admin", "services", "gecoosac", "status"}, call("act_status"))
	page.leaf = true
end

function act_status()
	local e = {}
	e = {
		-- BusyBox pgrep -x does not match this statically linked Go process
		-- even though its comm is "gecoosac", and pgrep without -f cannot
		-- match the absolute path used by procd.  Anchor the -f pattern so
		-- the shell running this very command line cannot self-match.
		running = luci.sys.call("pgrep -f '^/usr/bin/gecoosac' >/dev/null") == 0
	}
	luci.http.prepare_content("application/json")
	luci.http.write_json(e)
end

function clear_upload()
    local path = "/tmp/gecoosac/upload/"
    luci.sys.call("rm -rf " .. path .. "/*")
    luci.http.status(200, "OK")
end
