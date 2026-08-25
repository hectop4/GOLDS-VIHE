incEpsSystem()
decEpsSystem()
incMemory()
internal_time = internal_time+dt

-- Timed functions tmp times
internal_time_tmp = internal_time_tmp+dt
tmp_SMDH = tmp_SMDH+dt
tmp_SDATF = tmp_SDATF+dt

-- Termiante simulation
if internal_time >= time_limit then
	sendEvent('ERROR')
end

-- -- Circular orbit propagation -- --
v1 = v1 + a1*dt 
v2 = v2 + a2*dt
v3 = v3 + a3*dt
x1 = x1 + v1*dt
x2 = x2 + v2*dt
x3 = x3 + v3*dt
a1 = acel*(-x1)/r
a2 = acel*(-x2)/r
a3 = acel*(-x3)/r


-- Applying earth rotation on coordinates calculation
theta = earth_speed*internal_time
x1_earth = x1*math.cos(theta) - x2*math.sin(theta)
x2_earth = x1*math.sin(theta) + x2*math.cos(theta)

Sat_lat = math.pi/2 - math.acos(x3 / r)
if x1_earth > 0 then
   Sat_long = math.atan(x2_earth / x1_earth)
elseif x1_earth < 0 and x2_earth >= 0 then
   Sat_long = math.atan(x2_earth / x1_earth) + math.pi
elseif x1_earth < 0 and x2_earth < 0 then
   Sat_long = math.atan(x2_earth / x1_earth) - math.pi
elseif x1_earth == 0 and x2_earth > 0 then
   Sat_long = math.pi / 2
elseif x1_earth == 0 and x2_earth < 0 then
   Sat_long = -math.pi / 2
end
Sat_lat = Sat_lat*180/math.pi
Sat_long = Sat_long*180/math.pi

-- Turn on transmitter on ground station
if Br2_Communication_state~=nil then	
	-- sunlight is illuminating the system
	if Br2_Communication_state:getName() == 'Receiver' then 
		if onGS() then
			sendEvent('COM_T_ON')
			sendEvent('ON_EDC')
		end
	else
		if onGS()==false then
			sendEvent('COM_T_OFF')
			sendEvent('OFF_EDC')
		end
	end
end

-- Turn on mag and slp on ROI
if Br2_Mag_state~=nil then
	if (not (Mag_always and SLP_always)) then
		-- sunlight is illuminating the system
		if Br2_Mag_state:getName() == 'Off' then 
			if onROI() then
				if not Mag_always then
					sendEvent('MAG_ON')
				end
				if not SLP_always then
					sendEvent('SLP_ON')
				end
			end
		else
			if onROI()==false then
				if not Mag_always then
					sendEvent('MAG_OFF')
				end
				if not SLP_always then
					sendEvent('SLP_OFF')
				end
			end
		end
	end
end

-- Timed OP SMDH
if Br2_SMDH_state~=nil then
	if not SMDH_always then	
		-- sunlight is illuminating the system
		if Br2_SMDH_state:getName() == 'Off' then 
			if tmp_SMDH > SMDH_off then
				tmp_SMDH = 0
				sendEvent('SMDH_ON')
			end
		else
			if tmp_SMDH > SMDH_on then
				tmp_SMDH = 0
				sendEvent('SMDH_OFF')
			end
		end
	end
end

-- Timed OP SDATF
if Br2_SDATF_state~=nil then	
	if not SDATF_always then
		-- sunlight is illuminating the system
		if Br2_SDATF_state:getName() == 'Off' then 
			if tmp_SDATF > SDATF_off then
				tmp_SDATF = 0
				sendEvent('SDATF_ON')
			end
		else
			if tmp_SDATF > SDATF_on then
				tmp_SDATF = 0
				sendEvent('SDATF_OFF')
			end
		end
	end
end



-- Change environment to sun or eclipse
if Environment_state~=nil then	
	-- sunlight is illuminating the system
	if Environment_state:getName() == 'sun' then
		if internal_time_tmp >= sun_orbital_period then
			internal_time_tmp = 0
			
			sendEvent('ECL')
			
			
			
		end		
	else
		if internal_time_tmp >= shadow_orbital_period then
			sendEvent('SUN')
			internal_time_tmp = 0
		end
	end
end

internalClockWriteAnalysisFile()
