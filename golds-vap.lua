-- NanoSatC-Br2 memory and power simulation with orbit propagation --
-- Coded by: André Ivo, Guilherme Venticinque, Gustavo Vicari, Matheus Miranda and Pedro Ângelo Carvalho --

path = sysProject:getPathProject()
file = sysProject:getNameProject()
filepath = path:gsub(file, "")..'sim_'..os.date("%Y")..os.date("%m")..os.date("%d")..os.date("%H")..os.date("%M")..os.date("%S")..'.csv'
print('Prepare analysis file: '..filepath)


-- Timeout multiplier
dt = 10 -- time step
time_limit = 100000000

-- Orbit definitions
orbital_period = 5820 -- Seconds
earth_speed = -7.292*10^(-5) -- rad/s
incl = 97.910 *math.pi/180
Sat_lat = 0 -- Initial latitute
Sat_long = 0 -- Initial Longitude
r = 6974408.0 -- circular orbit radius
mu = 3.986004*10^14 
acel = mu/r^2 -- radial acceleration
x1 = r
x2 = 0
x3 = 0
v1 = 0
v2 = math.sqrt(mu/r)*math.cos(incl)
v3 = math.sqrt(mu/r)*math.sin(incl)
a1 = acel*(-x1)/r
a2 = acel*(-x2)/r
a3 = acel*(-x3)/r

-- operation scheduling
SMDH_on = orbital_period * 10
SMDH_off = orbital_period * 6
SDATF_on = orbital_period * 1
SDATF_off = orbital_period * 15
sw_on=SDATF_on
sw_off=SDATF_off

-- Intermittent operation or always on?
SMDH_always = true -- true for always on, false for scheduled operation
SDATF_always = true
SLP_always = true
Mag_always = true
Sw_always=true

-- Maximum current of battery when are full is 2600 mAh
battery_maximum_current = 2.6
-- Maximum voltage of battery when are full is 7,4V 
battery_maximum_voltage = 7.4
-- level battery 
battery = battery_maximum_current * battery_maximum_voltage

-- Internal memory
maximum_memory = 1000000000000000
memory = 0

-- Data generation
SLP_data = 800 * dt
SMDH_data = 5 * dt
SDATF_data = 512 * dt
MAG_data = 96 * dt
OBC_data = 30 * dt
EDC_data= 230*dt
downlink = 4800 * dt

--
totalDrop = 0;

-- RATE = minutes * segundos
RATE = 60*60



-- maximun power [W] 
maximum_battery = battery_maximum_current * battery_maximum_voltage

-- mininum power [W]
-- For the purpose of the simulation, let's consider that the battery operates linearly
-- Applying a rule of 3:
--     from 8.2 to 5V (3.2V range) it has 19.24 Wh of charge
--     from 8.2 to 6V (2.2V load) represents X
--     X = 19.24 * 2.2 / 3.2 = 13.22 Wh 
-- mininum_battery = maximum_battery * 2.2 / 3.2
mininum_battery = maximum_battery * 0.3



-- orbital period with the light of sun = 2/3 of orbital_period
sun_orbital_period = 3880

-- orbital period without the light of sun = 1/3 of orbital_period
shadow_orbital_period = 1940

-- Ground Stations
GS_Natal_lat = -5.83
GS_Natal_long = -35.21

GS_SM_lat = -29.71
GS_SM_long = -53.71

GS_dist = 18

ROI_lat1 = -70
ROI_lat2 = 0
ROI_long1 = -100 
ROI_long2 = -20

-- EPS charge in watts per seconds = 2.2Wh / (60 minutos * 60 segundos)
eps_watts_up = 3.7 * dt


-- Power of Bus
powerBus = 0.250 * dt
-- Power of Mag
powerMag = 0.016 * dt
-- Power of OBC
powerOBC = 0.383 * dt
-- Power of Receiver
powerCOMReceiver = 0.193 * dt
-- Power of Transmiter
powerCOMTransmiter = 1.078 * dt
-- Power of SDATF
powerSDATF = 0.264 * dt
-- Power of SLP
powerSLP = 0.800 * dt
-- Power of SMDH
powerSMDH = 1.092 * dt

powerEDC=1.5*dt

-- Internal time
internal_time = 0
internal_time_tmp = 3960 - 1500
tmp_SMDH = 0
tmp_SDATF = 0


if SMDH_always then
	sendEvent('SMDH_ON')
end
if SDATF_always then
	sendEvent('SDATF_ON')
end
if Mag_always then
	sendEvent('MAG_ON')
end
if SLP_always then
	sendEvent('SLP_ON')
end
-- Functions

function incBattery()
	battery = math.min(maximum_battery, battery+eps_watts_up/RATE)	
end

function decBattery(power)
	battery = math.max(mininum_battery, battery-power)	
	if battery <= mininum_battery then
		offAllPayloads()
		sendEvent('ERROR')
	end
end

function offAllPayloads()
	sendEvent('COM_OFF')
	sendEvent('SDATF_OFF')
	sendEvent('SLP_OFF')
	sendEvent('SMDH_OFF')
	sendEvent('ALERT')
	sendEvent('COM_T_OFF')
	sendEvent('MAG_OFF')
end

function powerDropBus()
	-- power / 60 minutes = watts / hour
	return powerBus/RATE
end

function powerDropOBC()
	-- power / 60 minutes = watts / hour
	if Br2_OBC_state ~= nil then
		-- OBC system is on
		if Br2_OBC_state:getName() ~= 'Off' then	
			return powerOBC/RATE
		end
	end
	return 0
end

function powerDropCommunication()
	-- power / 60 minutes = watts / hour
	if Br2_Communication_state ~= nil then
		-- Communication is Receive
		if Br2_Communication_state:getName() == 'Receiver' then	
			return powerCOMReceiver/RATE
		-- Communication is Transmiter
		elseif Br2_Communication_state:getName() == 'Transmiter' then	
			return powerCOMTransmiter/RATE
		elseif Br2_Communication_state:getName() == 'Re/Tr' then	
			return (powerCOMReceiver+powerCOMTransmiter)/RATE
		end
	end
	return 0
end

function powerDropSDATF()
	-- power / 60 minutes = watts / hour
	if Br2_SDATF_state ~= nil then
		-- SDATF system is on
		if Br2_SDATF_state:getName() == 'On' then	
			return powerSDATF/RATE
		end
	end
	return 0
end

function powerDropMAG()
	-- power / 60 minutes = watts / hour
	if Br2_Mag_state ~= nil then
		-- Mag system is on
		if Br2_Mag_state:getName() == 'On' then	
			return powerMag/RATE
		end
	end
	return 0
end

function powerDropSLP()
	-- power / 60 minutes = watts / hour
	if Br2_SLP_state ~= nil then
		-- SLP system is on
		if Br2_SLP_state:getName() == 'On' then	
			return powerSLP/RATE
		end
	end
	return 0
end

function powerDropSMDH()
	-- power / 60 minutes = watts / hour
	if Br2_SMDH_state ~= nil then
		-- SMDH system is on
		if Br2_SMDH_state:getName() == 'On' then	
			return powerSMDH/RATE
		end
	end
	return 0
end

function incEpsSystem()
	if Br2_Eps_state ~= nil then
		-- EPS system is on
		if Br2_Eps_state:getName() == 'On' then			
			if Environment_state~=nil then	
				-- sunlight is illuminating the system
				if Environment_state:getName() == 'sun' then
					incBattery()		
				end
			end
		end
	end
end

function decEpsSystem()
	-- power of bus
	totalDrop = totalDrop + powerDropBus()
	-- power of OBC
	totalDrop = totalDrop + powerDropOBC()
	-- power of communication
	totalDrop = totalDrop + powerDropCommunication()
	-- power of SDATF	
	totalDrop = totalDrop + powerDropSDATF()
	-- power of SLP	
	totalDrop = totalDrop + powerDropSLP()
	-- power of SMDH	
	totalDrop = totalDrop + powerDropSMDH()
	-- Power of Mag
	totalDrop = totalDrop + powerDropMAG()

	--print(totalDrop)
	decBattery(totalDrop)	
end

function onGS()
	if math.sqrt((Sat_lat - GS_Natal_lat)^2 + (Sat_long - GS_Natal_long)^2) < 18 then
		return true
	else
		if math.sqrt((Sat_lat - GS_SM_lat)^2 + (Sat_long - GS_SM_long)^2) < 18 then
			return true
		else
			return false
		end
	end
end

function onROI()
	if ((ROI_lat1 < Sat_lat) and (Sat_lat < ROI_lat2) and (ROI_long1 < Sat_long) and (Sat_long < ROI_long2)) then
		return true
	else
		return false
	end
end

function incMemory()
	memory = math.max(0, memory - downlink + SLP_data + SMDH_data + SDATF_data + MAG_data + OBC_data)
	if memory > maximum_memory then
		offAllPayloads()
		sendEvent('ERROR')
	end
end

function printTM()
	print('####################################################')
	print('####################################################')
	if Br2_OBC_state ~= nil then
		print('# br2_obc: '..Br2_OBC_state:getName())
	end
	if Br2_Eps_state ~= nil then
		print('# br2_eps: '..Br2_Eps_state:getName())
		print('# br2_eps battery level: '..battery)
	end
	if Br2_Communication_state ~= nil then
		print('# br2_communication: '..Br2_Communication_state:getName())
	end
	if Br2_SDATF_state ~= nil then
		print('# br2_sdatf: '..Br2_SDATF_state:getName())
	end
	if Br2_SLP_state ~= nil then
		print('# br2_slp: '..Br2_SLP_state:getName())
	end
	if Br2_SMDH_state ~= nil then
		print('# br2_smdh: '..Br2_SMDH_state:getName())
	end
	print('####################################################')
	print('####################################################')
end

function getPath(str, sep)
    sep = sep or '/' 
    return str:match("(.*"..sep..")")
end

function writeAnalysisFile(data)	
	local file = io.open(filepath, "a+")
	file:write(data)
	file:close()
end

function internalClockWriteAnalysisFile()
	env = '';
	obc = '';
	eps = '';
	communication = '';
	sdatf = '';
	slp = '';
	smdh = '';
	mag = '';
	edc='';	


	if Environment_state ~= nil then
		env = Environment_state:getName()
	end	
	if Br2_OBC_state ~= nil then
		obc = Br2_OBC_state:getName()
	end
	if Br2_Eps_state ~= nil then
		eps = Br2_Eps_state:getName()
	end
	if Br2_Communication_state ~= nil then
		communication = Br2_Communication_state:getName()
	end
	if Br2_SDATF_state ~= nil then
		sdatf = Br2_SDATF_state:getName()
	end
	if Br2_SLP_state ~= nil then
		slp = Br2_SLP_state:getName()
	end
	if Br2_SMDH_state ~= nil then
		smdh = Br2_SMDH_state:getName()
	end
	if Br2_Mag_state ~= nil then
		mag = Br2_Mag_state:getName()
	end
	if BR2_EDC_state~=nil then
		edc= BR2_EDC_state:getName()
	end
	tmp_bat = battery/maximum_battery*100
	tmp_bat = tmp_bat..''
	--tmp_bat = tmp_bat:gsub("(%.)","%,")
	tmp_long = Sat_long..''
	--tmp_long = tmp_long:gsub("(%.)","%,")
	tmp_lat = Sat_lat..''
	--tmp_lat = tmp_lat:gsub("(%.)","%,")
	tmp_memory = memory/maximum_memory*100
	tmp_memory = tmp_memory..''
	--tmp_memory = tmp_memory:gsub("(%.)","%,")
	tmp_totalDrop = totalDrop..''
	--tmp_totalDrop = tmp_totalDrop:gsub("(%.)","%,")
	writeAnalysisFile(internal_time..';'..tmp_bat..';'..tmp_memory..';'..env..';'..obc..';'..eps..';'..communication..';'..sdatf..';'..slp..';'..smdh..';'..mag..';'..tmp_long..';'..tmp_lat..';'..tmp_totalDrop..';'..edc..'\n')
	totalDrop = 0;
end

writeAnalysisFile('time(s);battery;memory;orbit;obc;eps;communication;sdatf;slp;smdh;mag;Longitude;Latitude;total_drop;edc\n')

