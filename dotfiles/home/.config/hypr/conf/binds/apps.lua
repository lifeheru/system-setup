-- binds/apps.lua  -  open your everyday programs.
-- (Screenshots are in binds/capture.lua.)
-- (Which program is which is set in conf/programs.lua.)

local apps = require("conf.programs")
local mod  = require("conf.binds.util").mod

hl.bind(mod .. " + Q",      hl.dsp.exec_cmd(apps.terminal))      -- terminal
hl.bind(mod .. " + Return", hl.dsp.exec_cmd(apps.terminal))      -- terminal (the other usual key)
hl.bind(mod .. " + B",      hl.dsp.exec_cmd(apps.browser))       -- browser
hl.bind(mod .. " + E",      hl.dsp.exec_cmd(apps.fileManager))   -- files
