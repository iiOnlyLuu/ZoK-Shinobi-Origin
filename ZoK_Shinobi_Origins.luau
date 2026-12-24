-- ZoK | Shinobi Origins | r34
local Players=game:GetService('Players')
local RS=game:GetService('ReplicatedStorage')
local Tags=game:GetService('CollectionService')
local RunService=game:GetService('RunService')
local Http=game:GetService('HttpService')
local TweenService=game:GetService('TweenService')
local player=Players.LocalPlayer
assert(game.GameId==10773435967,'Shinobi Origins only')
local env=getgenv and getgenv()or _G

local function requireGame(module)
 local identity=getthreadidentity();setthreadidentity(2)
 local ok,value=pcall(require,module);setthreadidentity(identity)
 assert(ok,value);return value
end
local client=player.PlayerScripts:WaitForChild('client')
local quests=requireGame(RS.shared.config.quests)
local bosses=requireGame(RS.shared.config.bosses)
local bossCatalog,bossById={},{}
for _,group in ipairs({{list=bosses.LIST,category='boss'},{list=bosses.RAID or{},category='raid'}})do
 for _,definition in ipairs(group.list)do if not bossById[definition.id]then
  local entry={id=definition.id,name=definition.name,level=definition.level,lair=definition.lair,category=group.category}
  table.insert(bossCatalog,entry);bossById[entry.id]=entry
 end end
end
local ninjaRank=requireGame(RS.shared.config.ninja_rank)
local state=requireGame(client.ui.state)
local givers=requireGame(client.quest_npcs)
local combat=requireGame(client.combat)
local network=requireGame(RS.network)
local chakra=requireGame(client.chakra)
local progression=requireGame(RS.shared.config.progression)
local items=requireGame(RS.shared.config.items)
local combatState=requireGame(client.combat_state)
local modes=requireGame(RS.shared.config.modes)
local beast=requireGame(RS.shared.config.beast)
local jutsus=requireGame(RS.shared.config.jutsus)
local aim=requireGame(client.aim)
local abilities=requireGame(RS.shared.config.abilities)
local kuromuRaid=requireGame(RS.shared.config.kuromu)
local shukakoRaid=requireGame(RS.shared.config.shukako)
local api={revision='r34'}
api.titleTracker={config=requireGame(RS.shared.config.titles),rows={}}
if env.ZoKShinobi then env.ZoKShinobi.destroy()end
env.ZoKShinobi=api
local alive,running=true,false
local mode='quest'
local rankRequest
local rankGoal
local cfg={equipmentPresets={},equipmentSlot=1,webhookUrl='',webhookEnabled=false,gameplayMode='Illegal',legitDistance=3.5,modeCEnabled=true,modeCLevel=0,modeZEnabled=true,modeZLevel=0,rank='D',autoChakra=false,bossAutoQuest=true,bossSelection={},distance=7,weaponSlot=1,hideKey='RightAlt',autoLevel=false,airSkills=true,pvpTarget=0,playerEsp=false,autoStats=false,statsSelection={},autoSkills=false,manualAim=true,autoSusanoo=false,skills={E=true,R=true,T=true,G=true,V=true,B=true,['RMB+E']=true}}
local connections={}
local visualTweens={}
-- Anti-AFK siempre activo mientras el Hub siga abierto.
local antiAfk={enabled=true,busy=false,pulses=0,last=-math.huge,error=nil}
local function antiAfkPulse()
 if not alive or antiAfk.busy or os.clock()-antiAfk.last<30 then return false end
 antiAfk.busy=true;antiAfk.last=os.clock()
 local virtualUser;local view=workspace.CurrentCamera and workspace.CurrentCamera.CFrame or CFrame.new()
 local ok,err=pcall(function()
  virtualUser=game:GetService('VirtualUser');virtualUser:CaptureController()
  virtualUser:Button2Down(Vector2.zero,view)
  task.wait(.05)
 end)
 -- Suelta el boton incluso si el Hub se cerro durante la espera.
 local released,releaseError=true,nil
 if virtualUser then released,releaseError=pcall(function()virtualUser:Button2Up(Vector2.zero,view)end)end
 antiAfk.busy=false
 if ok and released then antiAfk.pulses+=1;antiAfk.error=nil;return true end
 antiAfk.error=tostring(err or releaseError);return false
end
table.insert(connections,player.Idled:Connect(function()task.spawn(antiAfkPulse)end))
function api.getAntiAFKState()return {enabled=alive and antiAfk.enabled,pulses=antiAfk.pulses,error=antiAfk.error}end
local folder='ZoKShinobi'
local file=folder..'/quests-'..player.UserId..'.json'
local function validHideKey(name)
 if type(name)~='string'or name=='Unknown'or name=='Escape'then return false end
 local ok,key=pcall(function()return Enum.KeyCode[name]end)
 return ok and key~=nil
end
local persist=type(readfile)=='function'and type(writefile)=='function'and type(isfile)=='function'
local skillKeys={'E','R','T','G','V','B','RMB+E'}
local ranks={'F','E','D','C','B','A','S'}
if persist then pcall(function()
 if not isfolder(folder)then makefolder(folder)end
 if isfile(file)then local saved=Http:JSONDecode(readfile(file));if table.find(ranks,saved.rank)then cfg.rank=saved.rank end;if type(saved.autoChakra)=='boolean'then cfg.autoChakra=saved.autoChakra end;if type(saved.autoLevel)=='boolean'then cfg.autoLevel=saved.autoLevel end;if type(saved.airSkills)=='boolean'then cfg.airSkills=saved.airSkills end
  if type(saved.equipmentPresets)=='table'then for n=1,3 do local v=saved.equipmentPresets[tostring(n)];if type(v)=='table'and type(v.loadout)=='table'then cfg.equipmentPresets[tostring(n)]=v end end end
  if type(saved.equipmentSlot)=='number'then cfg.equipmentSlot=math.clamp(math.floor(saved.equipmentSlot),1,3)end
  if type(saved.farmEquipment)=='table'and type(saved.farmEquipment.loadout)=='table'then cfg.farmEquipment=saved.farmEquipment end
  if type(saved.webhookUrl)=='string'then cfg.webhookUrl=saved.webhookUrl end
  if type(saved.webhookEnabled)=='boolean'then cfg.webhookEnabled=saved.webhookEnabled end
  if type(saved.autoStats)=='boolean'then cfg.autoStats=saved.autoStats end
  if type(saved.statsSelection)=='table'then for _,stat in ipairs(progression.STATS)do if saved.statsSelection[stat.id]==true then cfg.statsSelection[stat.id]=true end end end
  if type(saved.playerEsp)=='boolean'then cfg.playerEsp=saved.playerEsp end
  if type(saved.autoSkills)=='boolean'then cfg.autoSkills=saved.autoSkills end
  if type(saved.manualAim)=='boolean'then cfg.manualAim=saved.manualAim end
  if type(saved.autoSusanoo)=='boolean'then cfg.autoSusanoo=saved.autoSusanoo end
  if saved.gameplayMode=='Legit'or saved.gameplayMode=='Illegal'then cfg.gameplayMode=saved.gameplayMode end
  if type(saved.legitDistance)=='number'then cfg.legitDistance=math.clamp(saved.legitDistance,3,6)end
  for _,key in ipairs({'modeCEnabled','modeZEnabled'})do if type(saved[key])=='boolean'then cfg[key]=saved[key]end end
  for _,key in ipairs({'modeCLevel','modeZLevel'})do if type(saved[key])=='number'then cfg[key]=math.clamp(math.floor(saved[key]),0,10)end end
  if type(saved.skills)=='table'then for _,key in ipairs(skillKeys)do if type(saved.skills[key])=='boolean'then cfg.skills[key]=saved.skills[key]end end end
  if type(saved.pvpTarget)=='number'and saved.pvpTarget>0 and saved.pvpTarget<1e16 then cfg.pvpTarget=math.floor(saved.pvpTarget)end
  if validHideKey(saved.hideKey)then cfg.hideKey=saved.hideKey end
  if type(saved.distance)=='number'then cfg.distance=math.clamp(saved.distance,3,25)end
  if saved.weaponSlot==1 or saved.weaponSlot==2 then cfg.weaponSlot=saved.weaponSlot end
  if type(saved.bossAutoQuest)=='boolean'then cfg.bossAutoQuest=saved.bossAutoQuest end
  if type(saved.bossSelection)=='table'then for _,boss in ipairs(bossCatalog)do if saved.bossSelection[boss.id]==true then cfg.bossSelection[boss.id]=true end end end
 end
end)end
local function save()if persist then pcall(writefile,file,Http:JSONEncode(cfg))end end
local function character()
 local c=player.Character;local h=c and c:FindFirstChildOfClass('Humanoid')
 return c,h,c and c:FindFirstChild('HumanoidRootPart')
end
-- Omite solo el rechazo local por estar en el aire; mantiene el lanzamiento normal.
local originalSkillGate=state.skill_gate
local function airSkillGate(id)
 local _,h=character()
 if alive and cfg.gameplayMode=='Illegal'and cfg.airSkills and h and h.Health>0 and h.FloorMaterial==Enum.Material.Air and jutsus.GROUNDED[id]then return nil end
 if originalSkillGate then return originalSkillGate(id)end
end
state.skill_gate=airSkillGate
-- Apuntado virtual: no cambia la camara ni el cursor.
local farmAimTarget
local pvp={enabled=false,message='OFF',redirects=0}
local originalAimPoint=aim.point
local function pvpPoint(characterModel,maxDistance,ground)
 if not alive or not pvp.enabled or running then return end
 if characterModel~=player.Character then return end
 local opponent=Players:GetPlayerByUserId(cfg.pvpTarget)
 if not opponent or opponent==player then pvp.message='Select an online player';return end
 local model=opponent.Character;local h=model and model:FindFirstChildOfClass('Humanoid')
 local target=model and model:FindFirstChild('HumanoidRootPart')
 local _,selfHumanoid,root=character()
 if not root or not selfHumanoid or selfHumanoid.Health<=0 or not target or not h or h.Health<=0 then pvp.message='Waiting for target respawn';return end
 if model:FindFirstChildOfClass('ForceField')then pvp.message='Target protected';return end
 local range=type(maxDistance)=='number'and math.max(0,maxDistance)or 500
 local point=target.Position
 if(point-root.Position).Magnitude>range then pvp.message='Target out of range';return end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={player.Character,model};params.RespectCanCollide=true;params.IgnoreWater=true
 if workspace:Raycast(root.Position,point-root.Position,params)then pvp.message='Target behind an obstacle';return end
 if ground then
  local hit=workspace:Raycast(point+Vector3.new(0,2,0),Vector3.new(0,-40,0),params)
  if not hit then pvp.message='No ground under target';return end
  point=hit.Position
 end
 if(point-root.Position).Magnitude>range then return end
 pvp.message='Target: @'..opponent.Name
 return point
end
local function farmAimPoint(characterModel,maxDistance,ground)
 if not alive or not running or characterModel~=player.Character or not farmAimTarget or not farmAimTarget.Parent then return end
 local target=farmAimTarget:FindFirstChild('HumanoidRootPart')or farmAimTarget.PrimaryPart
 local health=farmAimTarget:FindFirstChildOfClass('Humanoid');local _,_,root=character()
 if not root or not target or not health or health.Health<=0 then return end
 local velocity=target.AssemblyLinearVelocity;local lead=velocity*.08
 if lead.Magnitude>1.25 then lead=lead.Unit*1.25 end
 local point=target.Position+lead;local range=type(maxDistance)=='number'and maxDistance or 500
 if ground then
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={player.Character,farmAimTarget};params.RespectCanCollide=true;params.IgnoreWater=true
  local hit=workspace:Raycast(point+Vector3.new(0,2,0),Vector3.new(0,-40,0),params)
  if not hit then return end;point=hit.Position
 end
 if(point-root.Position).Magnitude<=range then return point end
end
-- El objetivo manual se adquiere al atacar, nunca por estar cerca de un NPC.
local manualAim={target=nil,expires=0,faceUntil=0,redirects=0}
do
local originalAttack=combat.attack
local manualMouse=player:GetMouse()
local function hostile(model)
 if not model or not model:IsA('Model')or not model:IsDescendantOf(workspace)or Players:GetPlayerFromCharacter(model)then return false end
 local h=model:FindFirstChildOfClass('Humanoid');local r=model:FindFirstChild('HumanoidRootPart')or model.PrimaryPart
 if not h or h.Health<=0 or not r or model:FindFirstChildOfClass('ForceField')then return false end
 local enemies=workspace:FindFirstChild('quest_enemies');local bossFolder=workspace:FindFirstChild('bosses')
 return model:GetAttribute('enemy')~=nil or model:GetAttribute('boss')~=nil or Tags:HasTag(model,'boss')or(enemies and model:IsDescendantOf(enemies))or(bossFolder and model:IsDescendantOf(bossFolder))or false
end
local function manualTargetPoint(maxDistance,ground)
 if not alive or not cfg.manualAim or running or pvp.enabled or os.clock()>manualAim.expires then manualAim.target=nil;return end
 local model=manualAim.target;if not hostile(model)then manualAim.target=nil;return end
 local _,h,root=character();local target=model:FindFirstChild('HumanoidRootPart')or model.PrimaryPart
 if not root or not h or h.Health<=0 then manualAim.target=nil;return end
 local point=target.Position;local range=math.min(type(maxDistance)=='number'and math.max(0,maxDistance)or 500,500)
 if(point-root.Position).Magnitude>range then return end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={player.Character,model};params.RespectCanCollide=true;params.IgnoreWater=true
 if workspace:Raycast(root.Position,point-root.Position,params)then return end
 if ground then local hit=workspace:Raycast(point+Vector3.new(0,2,0),Vector3.new(0,-40,0),params);if not hit then return end;point=hit.Position end
 if(point-root.Position).Magnitude<=range then return point end
end
-- Prioriza el jefe vivo mas cercano, aunque el cursor no este encima.
local function nearestManualBoss(root)
 local chosen,best=nil,100
 local seen={}
 local function consider(model)
  if seen[model]then return end;seen[model]=true
  if not hostile(model)then return end
  local part=model:FindFirstChild('HumanoidRootPart')or model.PrimaryPart
  local distance=(part.Position-root.Position).Magnitude
  if distance<=100 and(not chosen or distance<best)then chosen=model;best=distance end
 end
 for _,model in ipairs(Tags:GetTagged('boss'))do consider(model)end
 local folder=workspace:FindFirstChild('bosses')
 for _,model in ipairs(folder and folder:GetChildren()or{})do consider(model)end
 return chosen
end
local function acquireManualTarget(melee)
 if not alive or cfg.gameplayMode=='Legit'or not cfg.manualAim or running or pvp.enabled or state.window()~=nil or state.screen()~='game'then return end
 local _,h,root=character();if not root or not h or h.Health<=0 then return end
 local chosen=nearestManualBoss(root);local part=manualMouse.Target;local model=part and part:FindFirstAncestorOfClass('Model')
 if not chosen and hostile(model)then
  local r=model:FindFirstChild('HumanoidRootPart')or model.PrimaryPart
  if(r.Position-root.Position).Magnitude<=(melee and 18 or 500)then chosen=model end
 end
 if not chosen and melee then
  local best=18
  for _,name in ipairs({'quest_enemies','bosses'})do
   local folder=workspace:FindFirstChild(name)
   for _,candidate in ipairs(folder and folder:GetChildren()or{})do if hostile(candidate)then
    local r=candidate:FindFirstChild('HumanoidRootPart')or candidate.PrimaryPart;local delta=r.Position-root.Position;local distance=delta.Magnitude
    if distance<best and distance>.01 and root.CFrame.LookVector:Dot(delta.Unit)>.35 then best=distance;chosen=candidate end
   end end
  end
 end
 if chosen then manualAim.target=chosen;manualAim.expires=os.clock()+6 end
 manualAim.faceUntil=os.clock()+.4
end
local function faceManualTarget()
 if os.clock()>manualAim.faceUntil then return end
 local point=manualTargetPoint(100,false);local _,_,root=character()
 if point and root then local flat=Vector3.new(point.X,root.Position.Y,point.Z);if(flat-root.Position).Magnitude>.1 then root.CFrame=CFrame.lookAt(root.Position,flat)end end
end
local function manualAttack(...)
 acquireManualTarget(true);faceManualTarget()
 return originalAttack(...)
end
combat.attack=manualAttack
table.insert(connections,RunService.PreSimulation:Connect(faceManualTarget))
table.insert(connections,game:GetService('UserInputService').InputBegan:Connect(function(event,processed)
 if processed or game:GetService('UserInputService'):GetFocusedTextBox()then return end
 if event.UserInputType==Enum.UserInputType.MouseButton1 then acquireManualTarget(true)
 elseif table.find({'E','R','T','G','V','B'},event.KeyCode.Name)then acquireManualTarget(false)end
end))
manualAim.point=manualTargetPoint;manualAim.attack=manualAttack;manualAim.originalAttack=originalAttack
end
local function silentAimPoint(characterModel,ignore,maxDistance,ground)
 if cfg.gameplayMode=='Legit'then
  local point=manualAim.legitPoint and manualAim.legitPoint(characterModel,maxDistance,ground)
  if point then return point end
  return originalAimPoint(characterModel,ignore,maxDistance,ground)
 end
 local farmPoint=farmAimPoint(characterModel,maxDistance,ground);if farmPoint then return farmPoint end
 local point=pvpPoint(characterModel,maxDistance,ground)
 if point then pvp.redirects+=1;return point end
 if characterModel==player.Character then local manualPoint=manualAim.point(maxDistance,ground);if manualPoint then manualAim.redirects+=1;return manualPoint end end
 return originalAimPoint(characterModel,ignore,maxDistance,ground)
end
aim.point=silentAimPoint
local function position(object)
 if object:IsA('Attachment')then return object.WorldPosition end
 if object:IsA('BasePart')then return object.Position end
 if object:IsA('Model')then return object:GetPivot().Position end
end
-- Sigue el punto y la zona del minijuego real; no envia resultados falsos.
local perfect={status='OFF',active=false,held=false,capture=nil,previous=nil}
do
 local function enabled()return alive and running and mode=='tony'and cfg.autoSusanoo end
 local function release()
  local callback=perfect.capture;perfect.capture=nil;perfect.held=false;perfect.active=false;perfect.previous=nil
  if callback then pcall(callback,false)end
 end
 local function control(position,zone,velocity,zoneVelocity)
  local desired=math.clamp(zoneVelocity+4.5*(zone-position),-.65,.65)
  return velocity<desired
 end
 local function stepPerfect(dt)
  if not enabled()or player:GetAttribute('suzanu_game')==nil then
   release();perfect.status=enabled()and'Waiting for minigame'or'OFF';return
  end
  local ui=player.PlayerGui:FindFirstChild('ShinobiUI');local overlay=ui and ui:FindFirstChild('Overlay');local gameUI=overlay and overlay:FindFirstChild('SuzanuTraining')
  local track=gameUI and gameUI:FindFirstChild('Track');local dot=track and track:FindFirstChild('Dot');local zone=track and track:FindFirstChild('Zone')
  local capture=chakra.capture
  if not gameUI or not gameUI.Visible or not dot or not zone or type(capture)~='function'then release();perfect.status='Waiting for minigame controls';return end
  if perfect.capture~=capture then release();perfect.capture=capture end
  perfect.active=true
  local position=1-(dot.Position.Y.Offset-6)/408
  local target=1-(zone.Position.Y.Offset-6)/408
  local previous=perfect.previous;local tick=math.clamp(dt,.001,1/30)
  local velocity=previous and math.clamp((position-previous.position)/tick,-.9,.9)or 0
  local zoneVelocity=previous and math.clamp((target-previous.zone)/tick,-.65,.65)or 0
  perfect.previous={position=position,zone=target}
  local hold=control(position,target,velocity,zoneVelocity)
  capture(hold);perfect.held=hold
  local percent=gameUI:FindFirstChild('Percent');perfect.status=percent and percent.Text or'Controlling minigame'
 end
 perfect.release=release;perfect.control=control;perfect.enabled=enabled
 table.insert(connections,RunService.PreRender:Connect(function(dt)
  local ok,err=pcall(stepPerfect,dt);if not ok then release();perfect.status='Error: '..tostring(err)end
 end))
end
function api.getAutoPerfectState()return {enabled=perfect.enabled(),active=perfect.active,held=perfect.held,status=perfect.status}end
-- Traslado rapido y posicion fija de combate.
local route={speed=120,collisions={},corrections=0}
-- Rutas a pie: MoveTo, saltos normales y sprint del juego. Nunca teletransporta.
do
 local service=game:GetService('PathfindingService')
 local animate=requireGame(client.animate)
 local inputService=game:GetService('UserInputService')
 local ground={generation=0,index=1,lastCompute=-math.huge,status='Idle',modeButtons={},lastCommand=0,aimAt=0}
 route.ground=ground
 local function manualControl()
  if inputService:GetFocusedTextBox()or ground.padInput then return true end
  for _,name in ipairs({'W','A','S','D','Space'})do if inputService:IsKeyDown(Enum.KeyCode[name])then return true end end
  if os.clock()<(ground.manualUntil or 0)then return true end
  if ground.userAction and(state.cast()or state.aiming())then return true end
  ground.userAction=false;return false
 end
 local function keys(w,a,s,d)
  ground.keys={W=w==true,A=a==true,S=s==true,D=d==true};ground.forward=ground.keys.W
 end
 local function walking(value)keys(value,false,false,false)end
 local function halt()
  keys(false,false,false,false);ground.direction=nil;ground.progressAt=os.clock()
  if ground.wasDriving and not manualControl()then pcall(function()player:Move(Vector3.zero,false)end)end
  ground.wasDriving=false
 end
 table.insert(connections,inputService.InputBegan:Connect(function(event)
  local name=event.KeyCode.Name
  if table.find({'W','A','S','D','Space','E','R','T','G','V','B'},name)or event.UserInputType==Enum.UserInputType.MouseButton1 then
   ground.manualUntil=os.clock()+.6;ground.userAction=true;ground.manualLast=true;halt()
  end
 end))
 table.insert(connections,inputService.InputChanged:Connect(function(event)
  if event.KeyCode==Enum.KeyCode.Thumbstick1 then ground.padInput=event.Position.Magnitude>.15 end
 end))
 local function flatDistance(a,b)local delta=a-b;return Vector3.new(delta.X,0,delta.Z).Magnitude end
 local function clearPath()
  halt()
  if ground.blocked then ground.blocked:Disconnect();ground.blocked=nil end
  if ground.path then ground.path:Destroy();ground.path=nil end
  ground.points=nil;ground.goal=nil;ground.computing=false;ground.repath=false;ground.generation+=1
 end
 local function reset()
  clearPath();ground.lastCompute=-math.huge;ground.lastCommand=0;ground.lastPosition=nil;ground.progressAt=nil;ground.status='Idle';ground.enemy=nil;ground.localRouting=false;ground.phase='approach';ground.phaseUntil=0;ground.shotUntil=0
  if ground.sprintBefore~=nil then
   if animate.sprint_on()~=ground.sprintBefore then animate.toggle_sprint()end
   ground.sprintBefore=nil
  end
 end
 -- Usa el punto del cuerpo mas cercano; el centro de un jefe gigante puede estar muy alto.
 local function bodyPoint(target,point)
  local localPoint=target.CFrame:PointToObjectSpace(point)
  local half=target.Size*.5
  return target.CFrame:PointToWorldSpace(Vector3.new(math.clamp(localPoint.X,-half.X,half.X),math.clamp(localPoint.Y,-half.Y,half.Y),math.clamp(localPoint.Z,-half.Z,half.Z)))
 end
 local function combatGoal(victim,root)
  local away=Vector3.new(root.Position.X-victim.Position.X,0,root.Position.Z-victim.Position.Z)
  if away.Magnitude<.1 then away=Vector3.new(0,0,1)end
  local point=bodyPoint(victim,root.Position)
  return Vector3.new(point.X,root.Position.Y,point.Z)+away.Unit*cfg.legitDistance
 end
 local function visibleRange(root,range)
  local target=route.follow;if not target or not target.Parent then return false end
  local point=bodyPoint(target,root.Position)
  if(root.Position-point).Magnitude>range then return false end
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={player.Character,target.Parent};params.RespectCanCollide=true;params.IgnoreWater=true
  return workspace:Raycast(root.Position,point-root.Position,params)==nil
 end
 local function inCombat(root)return visibleRange(root,cfg.legitDistance+1.5)end
 local function setEnemy(target)
  if ground.enemy==target then return end
  clearPath();ground.localRouting=false;ground.enemy=target;ground.phase='approach';ground.phaseUntil=0;ground.shotUntil=0
 end
 local function phase(name,duration)
  ground.phase=name;ground.phaseUntil=os.clock()+duration
  if name=='melee'then ground.shotUntil=0;ground.strafeUntil=os.clock()+.12+math.random()*.08 end
  ground.side=math.random()<.5 and'A'or'D'
 end
 local function safeStep(root,key)
  local delta=route.follow and(route.follow.Position-root.Position)or ground.direction or root.CFrame.LookVector
  local forward=Vector3.new(delta.X,0,delta.Z)
  if forward.Magnitude<.1 then return false end
  forward=forward.Unit;local right=Vector3.new(-forward.Z,0,forward.X)
  local direction=key=='S'and-forward or(key=='A'and-right or right)
  if direction.Magnitude<.1 then return false end
  direction=direction.Unit*3
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={player.Character,route.follow and route.follow.Parent};params.RespectCanCollide=true;params.IgnoreWater=true
  if workspace:Raycast(root.Position,direction,params)then return false end
  return workspace:Raycast(root.Position+direction+Vector3.new(0,2,0),Vector3.new(0,-10,0),params)~=nil
 end
 local function combatStep(root)
  if not route.follow then return false end
  setEnemy(route.follow)
  if ground.phase~='approach'and not visibleRange(root,35)then phase('approach',0)end
  if ground.phase=='approach'then
   if not inCombat(root)then
    if cfg.autoSkills and visibleRange(root,35) and ground.hasSkill()then phase('skills',2)else return false end
   else phase('melee',1.2+math.random()*.8)end
  end
  if animate.sprint_on()then animate.toggle_sprint()end
  ground.direction=nil
  if ground.phase=='melee'then
   if not inCombat(root)then phase('approach',0);return false end
   if os.clock()>=ground.phaseUntil and not(cfg.autoSkills and ground.hasSkill and ground.hasSkill())then ground.phaseUntil=os.clock()+.25 end
   if os.clock()>=ground.phaseUntil then phase('retreat',1.2);ground.retreatDistance=8+math.random()*3
   else
    if os.clock()<(ground.strafeUntil or 0)and safeStep(root,ground.side)then keys(false,ground.side=='A',false,ground.side=='D')else halt()end
    ground.status='Melee burst';return true
   end
  end
  if ground.phase=='retreat'then
   if flatDistance(root.Position,route.follow.Position)>=ground.retreatDistance or os.clock()>=ground.phaseUntil then phase('skills',1.2+math.random()*.8)
   elseif safeStep(root,'S')then keys(false,false,true,false);ground.status='Backing away';return true
   elseif safeStep(root,ground.side)then keys(false,ground.side=='A',false,ground.side=='D');ground.status='Sidestepping';return true
   else phase('skills',1)end
  end
  if ground.phase=='skills'then
   halt();ground.status='Ranged skills'
   if not state.cast() and not state.aiming() and (os.clock()>=ground.phaseUntil or not cfg.autoSkills or not ground.hasSkill())then phase('approach',0);return false end
   return true
  end
  return false
 end
 local function requestPath(root,goal)
  if ground.computing or os.clock()-ground.lastCompute<1.5 then return end
  clearPath();ground.lastCompute=os.clock();ground.computing=true;ground.goal=goal;ground.status='Finding walking route'
  local generation=ground.generation;local from=root.Position
  task.spawn(function()
   local path
   local function compute(destination)
    local candidate=service:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true,AgentCanClimb=true,WaypointSpacing=4})
    local ok=pcall(function()candidate:ComputeAsync(from,destination)end)
    if ok and candidate.Status==Enum.PathStatus.Success then return candidate end
    candidate:Destroy()
   end
   local ok,err=pcall(function()
    if not ground.localRouting or(goal-from).Magnitude<30 then path=compute(goal)end
    if path then ground.localRouting=false;return end
    -- El mapa puede tener regiones de navegacion desconectadas o sin cargar.
    -- Los tramos cortos siguen usando rutas normales y conservan las colisiones.
    local delta=Vector3.new(goal.X-from.X,0,goal.Z-from.Z)
    if delta.Magnitude<1 then return end
    local direction=delta.Unit
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={player.Character};params.RespectCanCollide=true;params.IgnoreWater=true
    for _,length in ipairs({24,12})do
     for _,angle in ipairs({0,35,-35,70,-70})do
      local radians=math.rad(angle)
      local step=Vector3.new(direction.X*math.cos(radians)-direction.Z*math.sin(radians),0,direction.X*math.sin(radians)+direction.Z*math.cos(radians))*math.min(length,delta.Magnitude)
      local endpoint=from+step
      local floor=workspace:Raycast(endpoint+Vector3.new(0,8,0),Vector3.new(0,-24,0),params)
      if floor and math.abs(floor.Position.Y-(from.Y-3))<=7 then
       path=compute(floor.Position+Vector3.new(0,3,0))
       if path then ground.localRouting=true;return end
      end
     end
    end
   end)
   if not alive or cfg.gameplayMode~='Legit'or not running or generation~=ground.generation then if path then path:Destroy()end;return end
   ground.computing=false
   if not ok or not path then
    if path then path:Destroy()end;ground.repath=true;ground.status=ok and'No walkable path; retrying'or('Path error: '..tostring(err));return
   end
   ground.path=path;ground.points=path:GetWaypoints();ground.index=math.min(2,#ground.points);ground.status=ground.localRouting and'Running local walking route'or'Running'
   ground.blocked=path.Blocked:Connect(function(index)if index>=ground.index then ground.repath=true end end)
  end)
 end
 local function aimPoint(maxDistance,onGround)
  if cfg.gameplayMode~='Legit'or not running or not route.follow or manualControl()then return end
  if ground.phase~='skills'and not state.cast()and not state.aiming()then return end
  local _,h,root=character();if not root or not h or h.Health<=0 or not visibleRange(root,math.min(35,type(maxDistance)=='number'and maxDistance or 35))then return end
  local point=bodyPoint(route.follow,root.Position)
  if os.clock()<(ground.shotUntil or 0)then
   local velocity=route.follow.AssemblyLinearVelocity
   local lead=velocity and Vector3.new(velocity.X,0,velocity.Z)*.06 or Vector3.zero
   if lead.Magnitude>1.25 then lead=lead.Unit*1.25 end
   point=point+lead+(ground.shotOffset or Vector3.zero)
  end
  if onGround then
   local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={player.Character,route.follow.Parent};params.RespectCanCollide=true;params.IgnoreWater=true
   local hit=workspace:Raycast(point+Vector3.new(0,2,0),Vector3.new(0,-40,0),params);if not hit then return end;point=hit.Position
  end
  if(point-root.Position).Magnitude<=(type(maxDistance)=='number'and maxDistance or 35)then return point end
 end
 local function aimAtEnemy()return aimPoint(35,false)end
 local function prepareSkill()
  ground.shotUntil=os.clock()+2
  ground.shotAccurate=math.random()<.9
  ground.shotOffset=ground.shotAccurate and Vector3.new((math.random()-.5)*.4,(math.random()-.5)*.4,0)or Vector3.new((math.random()<.5 and -1 or 1)*(3+math.random()*2),math.random(),0)
  ground.aimAt=-math.huge;aimAtEnemy(true)
 end
 local function advanceGround(_dt)
  local _,h,root=character();if not root or not h or h.Health<=0 then reset();return end
  ground.speed=h.WalkSpeed
  if ground.sprintBefore==nil then ground.sprintBefore=animate.sprint_on()end
  if(not route.follow or ground.phase=='approach')and not animate.sprint_on()then animate.toggle_sprint()end
  if route.follow then
   local victim=route.follow.Parent;local health=victim and victim:FindFirstChildOfClass('Humanoid')
   if not health or health.Health<=0 then reset();return end
   route.goal=combatGoal(route.follow,root)
  end
  if manualControl()then halt();ground.manualLast=true;ground.status='Player control';return end
  if ground.manualLast then ground.manualLast=false;ground.repath=true;ground.lastPosition=nil end
  if state.cast()or state.aiming()or chakra.charging()then halt();ground.status='Native combat action';return end
  if route.follow and combatStep(root)then aimAtEnemy();return end
  if not route.follow and flatDistance(root.Position,route.goal)<=2 and math.abs(root.Position.Y-route.goal.Y)<6 then halt();ground.status='Arrived';return end
  if not ground.lastPosition or(root.Position-ground.lastPosition).Magnitude>1 then ground.lastPosition=root.Position;ground.progressAt=os.clock()
  elseif os.clock()-(ground.progressAt or os.clock())>3 then ground.repath=true;ground.progressAt=os.clock();h.Jump=true end
  if ground.goal and(ground.goal-route.goal).Magnitude>7 then ground.repath=true end
  if not ground.points or ground.repath then requestPath(root,route.goal)end
  local point=ground.points and ground.points[ground.index]
  while point and flatDistance(root.Position,point.Position)<2 and math.abs(root.Position.Y-point.Position.Y)<6 do ground.index+=1;point=ground.points[ground.index]end
  if not point then
   halt()
   if not ground.computing and os.clock()-ground.lastCompute>1.5 then ground.repath=true end
   return
  end
  if os.clock()-ground.lastCommand>=.15 then
   ground.lastCommand=os.clock()
   if point.Action==Enum.PathWaypointAction.Jump then h.Jump=true end
  end
  local direction=Vector3.new(point.Position.X-root.Position.X,0,point.Position.Z-root.Position.Z)
  ground.direction=direction.Magnitude>.1 and direction.Unit or nil
  walking(ground.direction~=nil)
 end
 ground.reset=reset;ground.advance=advanceGround;ground.combatGoal=combatGoal;ground.inCombat=inCombat;ground.aim=aimAtEnemy;ground.halt=halt;ground.setEnemy=setEnemy;ground.skillRange=function(root)return visibleRange(root,35)end;ground.prepareSkill=prepareSkill;ground.manual=manualControl
 manualAim.legitPoint=function(model,maxDistance,onGround)if model==player.Character then return aimPoint(maxDistance,onGround)end end
 local renderKey='ZoKLegitNavigation-'..player.UserId
 ground.destroy=function()reset();manualAim.legitPoint=nil;RunService:UnbindFromRenderStep(renderKey)end
 -- Usa el mismo vector de movimiento que el control normal, sin simular teclas ni girar la camara.
 RunService:BindToRenderStep(renderKey,Enum.RenderPriority.Input.Value+2,function()
  if not alive or cfg.gameplayMode~='Legit'or not running or player:GetAttribute('suzanu_game')~=nil then halt();return end
  if manualControl()then ground.manualLast=true;ground.wasDriving=false;keys(false,false,false,false);ground.status='Player control';return end
  local ok,err=pcall(function()
   local _,h,root=character();if not root or not h or h.Health<=0 then halt();return end
   local direction=ground.direction
   if not direction and route.follow then local delta=route.follow.Position-root.Position;direction=Vector3.new(delta.X,0,delta.Z)end
   local held=ground.keys or{}
   if direction and direction.Magnitude>.01 and(held.W or held.A or held.S or held.D)then
    local forward=direction.Unit;local right=Vector3.new(-forward.Z,0,forward.X)
    local vector=forward*((held.W and 1 or 0)-(held.S and 1 or 0))+right*((held.D and 1 or 0)-(held.A and 1 or 0))
    ground.wasDriving=true;player:Move(vector.Magnitude>1 and vector.Unit or vector,false)
   elseif ground.wasDriving then player:Move(Vector3.zero,false);ground.wasDriving=false end
  end)
  if not ok then halt();ground.status='Navigation control error: '..tostring(err)end
 end)
end
local function stopMove()
 route.ground.reset();farmAimTarget=nil
 route.goal=nil;route.follow=nil;route.expected=nil;route.castEnemy=nil;route.castOffset=nil
 if route.velocity then route.velocity:Destroy();route.velocity=nil end
 if route.attachment then route.attachment:Destroy();route.attachment=nil end
 for part,value in pairs(route.collisions)do if part.Parent then part.CanCollide=value end end
 table.clear(route.collisions)
 if route.humanoid and route.humanoid.Parent then route.humanoid.AutoRotate=route.autoRotate end
 route.humanoid=nil
 local _,h,r=character();if h and r and(cfg.gameplayMode=='Illegal'or not route.ground.manual())then h:MoveTo(r.Position)end
 if cfg.gameplayMode=='Illegal'and h and r then r.AssemblyLinearVelocity=Vector3.zero;r.AssemblyAngularVelocity=Vector3.zero
  local look=r.CFrame.LookVector;local flat=Vector3.new(look.X,0,look.Z);if flat.Magnitude>.1 then r.CFrame=CFrame.lookAt(r.Position,r.Position+flat)end
 end
end
local function move(destination,range)
 farmAimTarget=nil
 local _,h,r=character();if not r or not h or h.Health<=0 then return false end
 route.follow=nil;route.goal=destination;route.updated=os.clock()
 if cfg.gameplayMode=='Legit'then local delta=r.Position-destination;return Vector3.new(delta.X,0,delta.Z).Magnitude<=(range or 6)and math.abs(delta.Y)<6 end
 return(r.Position-destination).Magnitude<=(range or 6)
end
function route.combatPoint(target)
 route.castEnemy=nil;route.castOffset=nil
 return target.Position+Vector3.new(0,cfg.distance,0)
end
local function hover(enemy)
 local _,h,r=character();local root=enemy:FindFirstChild('HumanoidRootPart')or enemy.PrimaryPart
 if not r or not h or h.Health<=0 or not root then return false end
 farmAimTarget=enemy
 route.follow=root;route.updated=os.clock()
 if cfg.gameplayMode=='Legit'then route.ground.setEnemy(root);route.goal=route.ground.combatGoal(root,r);return route.ground.inCombat(r)or(route.ground.phase=='skills'and route.ground.skillRange(r))end
 route.goal=route.combatPoint(root)
 return(r.Position-route.goal).Magnitude<=2
end
local function advance(dt)
 if player:GetAttribute('suzanu_game')~=nil then route.ground.halt();local _,h,r=character();if h and r then h:MoveTo(r.Position)end;if route.velocity then route.velocity.VectorVelocity=Vector3.zero end;return end
 if not alive or not running or not route.goal then return end
 local c,h,r=character()
 if not c or not r or not h or h.Health<=0 or os.clock()-(route.updated or 0)>1.5 then stopMove();return end
 if cfg.gameplayMode=='Legit'then route.ground.advance(dt);return end
 if route.follow then
  local victim=route.follow.Parent;local health=victim and victim:FindFirstChildOfClass('Humanoid')
  if not victim or not health or health.Health<=0 then stopMove();return end
  route.goal=route.combatPoint(route.follow)
 end
 if route.humanoid~=h then route.humanoid=h;route.autoRotate=h.AutoRotate;h.AutoRotate=false;h:Move(Vector3.zero)end
 for _,part in ipairs(c:GetDescendants())do if part:IsA('BasePart')then
  if route.collisions[part]==nil then route.collisions[part]=part.CanCollide end
  part.CanCollide=false
 end end
 if not route.velocity or route.velocity.Parent~=r then
  if route.velocity then route.velocity:Destroy()end;if route.attachment then route.attachment:Destroy()end
  route.attachment=Instance.new('Attachment');route.attachment.Name='ZoKMove';route.attachment.Parent=r
  local velocity=Instance.new('LinearVelocity');velocity.Attachment0=route.attachment;velocity.RelativeTo=Enum.ActuatorRelativeTo.World;velocity.ForceLimitsEnabled=false;velocity.Parent=r;route.velocity=velocity
 end
 if route.expected and(r.Position-route.expected).Magnitude>10 and os.clock()-(route.lastCorrection or 0)>1 then
  route.speed=math.max(30,route.speed*.6);route.corrections+=1;route.lastCorrection=os.clock()
 elseif route.speed<120 and os.clock()-(route.lastCorrection or 0)>5 then
  route.speed=math.min(120,route.speed+math.min(dt,.1)*6)
 end
 local delta=route.goal-r.Position
 local velocity=delta.Magnitude>.2 and delta.Unit*math.min(route.speed,delta.Magnitude/math.max(dt,.01))or Vector3.zero
 -- Avanza por pasos cortos; algunos controladores del juego pisan la velocidad horizontal.
 local displacement=velocity*math.min(dt,.05)
 r.CFrame=r.CFrame+displacement;route.expected=r.Position
 route.velocity.VectorVelocity=Vector3.zero;r.AssemblyLinearVelocity=Vector3.zero;r.AssemblyAngularVelocity=Vector3.zero
 if route.follow and delta.Magnitude<15 then
  -- Acostado boca abajo: mira al enemigo desde arriba.
  local look=route.follow.CFrame.LookVector;local forward=Vector3.new(look.X,0,look.Z)
  if forward.Magnitude<.01 then forward=Vector3.new(0,0,-1)end
  r.CFrame=CFrame.lookAt(r.Position,r.Position-Vector3.yAxis,forward.Unit)
 elseif delta.Magnitude>1 then
  local flat=Vector3.new(delta.X,0,delta.Z)
  if flat.Magnitude>.1 then r.CFrame=CFrame.lookAt(r.Position,r.Position+flat)end
 end
end
table.insert(connections,RunService.PreSimulation:Connect(advance))
-- Recuperacion en segundo plano, sin llamar al controlador de animaciones.
-- El servidor conserva su propia cantidad de chakra y puede corregir la prediccion local.
local chakraStatus='OFF'
local autoCharge={active=false,maximum=nil,fullSince=nil,started=0,lastValue=nil,lastRestart=-math.huge,retryAfter=0,restarts=0}
local function releaseAutoCharge()
 if autoCharge.active then
  autoCharge.active=false;autoCharge.fullSince=nil
  network.chakra_charge.Fire(false)
 end
end
local function regenerate(dt)
 if not alive or not cfg.autoChakra then releaseAutoCharge();return end
 if player:GetAttribute('suzanu_game')~=nil then releaseAutoCharge();chakraStatus='Minigame';return end
 local _,h=character()
 if not h or h.Health<=0 or state.screen()~='game'then releaseAutoCharge();chakraStatus='Waiting for character';return end
 -- No cancela una carga o transformacion manual que use el mismo canal.
 if chakra.charging()then autoCharge.active=false;autoCharge.fullSince=nil;autoCharge.maximum=nil;autoCharge.lastValue=nil;chakraStatus='Manual charge / transformation';return end
 local values=state.player;local current,maximum=values.chakra(),values.chakra_max()
 if maximum<=0 then releaseAutoCharge();return end
 if autoCharge.maximum~=maximum then
  releaseAutoCharge();autoCharge.maximum=maximum;autoCharge.lastValue=nil
 end
 -- Una correccion o un ataque puede invalidar la peticion anterior. Reinicia con margen, sin spam.
 if autoCharge.active and autoCharge.lastValue and autoCharge.lastValue-current>math.max(12,maximum*.025)and os.clock()-autoCharge.lastRestart>=2 then
  releaseAutoCharge();autoCharge.lastRestart=os.clock();autoCharge.retryAfter=os.clock()+.15;autoCharge.restarts+=1
 end
 autoCharge.lastValue=current
 if os.clock()<autoCharge.retryAfter then chakraStatus='Restarting background charge';return end
 if current>=maximum and not autoCharge.active then chakraStatus='Full';return end
 if not autoCharge.active then
  network.chakra_charge.Fire(true)
  autoCharge.active=true;autoCharge.started=os.clock();autoCharge.fullSince=nil
 end
 local bonus=state.bonus(combatState.in_combat()and'chakra_regen_fight'or'chakra_regen_calm')or 0
 local profile=state.profile();local worn=profile and items.worn_bonus(profile.outfit,profile.cloak,profile.level)
 local rate=state.scaled(progression.CHAKRA_CHARGE_RATE,'chakra_regen')*(1+bonus/100)*(1+(worn and worn.chakra_regen or 0)/100)
 if current<maximum then
  values.chakra(math.min(maximum,current+math.max(0,rate)*math.min(dt,.1)))
  autoCharge.lastValue=values.chakra()
  autoCharge.fullSince=nil;chakraStatus='Background regeneration'
 else
  autoCharge.fullSince=autoCharge.fullSince or os.clock()
  if os.clock()-autoCharge.fullSince>=2+2*player:GetNetworkPing()then releaseAutoCharge();chakraStatus='Full'end
 end
end
table.insert(connections,RunService.Heartbeat:Connect(function(dt)
 local ok,err=pcall(regenerate,dt)
 if not ok then pcall(releaseAutoCharge);chakraStatus='Error: '..tostring(err)end
end))
-- Guarda la barra en viajes largos y activa las formas cerca del destino.
local travelModes={last=0,message='Ready',near=false,pending=nil,buttons={},levels={},signature=''}
local function releaseModeCharge()
 local pending=travelModes.pending
 if pending then
  if pending.kind=='beast'then network.beast_charge.Fire(0)else network.mode_charge.Fire(false)end
  travelModes.pending=nil
 end
end
local function maximumForms()
 local selected=modes.get(state.equipped_bloodline())
 local modeLevel=0
 if selected and selected.tomoe then
  modeLevel=math.min(selected.tomoe,state.tomoe_cap())
  if state.mode_awakened()then modeLevel=selected.tomoe+1 end
 elseif selected and state.mode_awakened()then modeLevel=1 end
 local family
 if beast.ability_kind and beast.kind then
  local modeSkill=state.skills()[abilities.MODE_SLOT or 1]
  family=modeSkill and beast.ability_kind(modeSkill.id)or beast.kind(beast.KUROMU)
 end
 local unlocked=player:GetAttribute(family and family.unlocked or beast.UNLOCKED)or 0
 local beastLevel=0
 for level in pairs(family and family.forms or beast.FORMS)do if type(level)=='number'and level<=unlocked then beastLevel=math.max(beastLevel,level)end end
 if not cfg.modeCEnabled then modeLevel=0 elseif cfg.modeCLevel>0 then modeLevel=math.min(modeLevel,cfg.modeCLevel)end
 if not cfg.modeZEnabled then beastLevel=0 elseif cfg.modeZLevel>0 then
  local requested=math.min(beastLevel,cfg.modeZLevel);beastLevel=0
  for level in pairs(family and family.forms or beast.FORMS)do if type(level)=='number'and level<=requested then beastLevel=math.max(beastLevel,level)end end
 end
 return modeLevel,beastLevel,selected,family
end
local function updateTravelModes()
 if cfg.gameplayMode=='Legit'and route.ground.manual()then releaseModeCharge();travelModes.message='Player control';return end
 -- Tony controla los 2 tomoe requeridos fuera de la caza, sin competir con las formas de viaje.
 if mode=='tony'and state.quest().id==''and player:GetAttribute('suzanu_fight')~=true then releaseModeCharge();return end
 if not alive or not running or not route.goal then releaseModeCharge();return end
 local _,h,r=character();if not r or not h or h.Health<=0 then releaseModeCharge();return end
 local distance=(route.goal-r.Position).Magnitude
 if distance>135 then travelModes.near=false elseif distance<=100 then travelModes.near=true end
 local now=os.clock()
 if not travelModes.near then
  releaseModeCharge()
  if now-travelModes.last<1 then return end
  travelModes.last=now
  if state.mode_active()or state.akuma()>0 then chakra.pick('akuma',0)end
  if state.beast_form()>0 then chakra.pick('beast',0)end
  travelModes.message='Modes OFF while traveling'
  return
 end
 local pending=travelModes.pending
 if pending then
  if now-pending.at>=modes.CHARGE_TIME+1.2 then releaseModeCharge();travelModes.last=now end
  return
 end
 if now-travelModes.last<1.5 or state.cast()or state.aiming()or chakra.charging()then return end
 local modeLevel,beastLevel,selected,family=maximumForms()
 local currentMode=state.mode_active()and(selected and selected.tomoe and selected.tomoe+1 or 1)or state.akuma()
 local currentBeast=state.beast_form()
 if family and state.beast_kind and state.beast_kind()~=family.id then currentBeast=0 end
 if currentMode>modeLevel then travelModes.last=now;chakra.pick('akuma',0);travelModes.message='Changing C mode';return end
 if currentBeast>beastLevel then travelModes.last=now;chakra.pick('beast',0);travelModes.message='Changing Z mode';return end
 if cfg.gameplayMode=='Legit'then
  if state.window()~=nil then travelModes.message='Close game menu to transform';return end
  if modeLevel>currentMode then
   travelModes.last=now
   if selected and selected.tomoe then chakra.go_level(modeLevel)
   elseif state.player.chakra()>=state.player.chakra_max()then chakra.hold(true)end
   travelModes.message='Activating native C mode';return
  end
  if beastLevel>currentBeast then travelModes.last=now;chakra.beast(beastLevel);travelModes.message='Activating native Z mode';return end
  travelModes.message='Selected native forms ready';return
 end

 if modeLevel>currentMode then
  if selected and selected.tomoe and modeLevel>selected.tomoe and state.mode()<modes.MIN then travelModes.message='Mode needs bar; waiting for hits'
  elseif selected and selected.tomoe then
   travelModes.last=now;network.mode_target.Fire(modeLevel);travelModes.pending={kind='mode',at=now};travelModes.message='Activating maximum bloodline mode';return
  elseif not modes.uses_bar(selected)or state.mode()>=modes.MIN then
   travelModes.last=now;network.mode_charge.Fire(true);travelModes.pending={kind='mode',at=now};travelModes.message='Activating bloodline mode';return
  end
 end
 if beastLevel>currentBeast then
  if beastLevel>=(family and family.bar_from or beast.BAR_FROM)and state.mode()<modes.MIN then travelModes.message='Beast form needs bar; waiting for hits';return end
  if state.player.chakra()<=0 then travelModes.message='Waiting for chakra';return end
  travelModes.last=now;network.beast_charge.Fire(beastLevel);travelModes.pending={kind='beast',at=now};travelModes.message='Activating maximum beast form';return
 end
 if modeLevel<=currentMode then travelModes.message='Maximum unlocked forms ready'end
end
table.insert(connections,RunService.Heartbeat:Connect(function()
 local ok,err=pcall(updateTravelModes);if not ok then travelModes.message='Error: '..tostring(err)end
end))
local chosen,requestAt,lastSwing,lastCollect=nil,-math.huge,0,0
local message='Ready'
local function allowed(q,forLevel)
 local profile=state.profile()
 if q and quests.offered and not quests.offered(q)then return false end
 if q and q.kind=='special'and state.special_ends()>state.clock()then return false end
 local request=mode=='rank'and rankRequest
 local automatic=forLevel or(request and request.automatic)or(not request and cfg.autoLevel)
 local letter=request and request.letter or cfg.rank
 return q and profile and(automatic and q.goal~='boss'or not automatic and q.rank==letter)and profile.level>=(q.level or 1)
end
local function candidates(forLevel)
 local all={}
 for _,entry in ipairs(givers.list())do
  local q=quests.get(entry.quest)
  if allowed(q,forLevel)and typeof(entry.at)=='Vector3'then all[entry.id]={id=entry.id,quest=q,at=entry.at}end
 end
 for _,npc in ipairs(Tags:GetTagged('quest_giver'))do
  local id=npc:GetAttribute('giver_id');local q=quests.get(npc:GetAttribute('quest'));local at=position(npc)
  if type(id)=='number'and allowed(q,forLevel)and at and not npc:GetAttribute('leaving')then all[id]={id=id,quest=q,at=at,npc=npc}end
 end
 return all
end
-- XP frente al esfuerzo estimado; incorpora las penalizaciones por rango del juego.
local function levelScore(entry,origin)
 local q=entry.quest;local profile=state.profile();if not profile then return end
 local rewards=quests.rewards(q,profile.level,0)
 local count=q.count or 1
 local health=quests.RANK_HP and quests.RANK_HP[q.rank]or 100
 local work=q.goal=='collect'and count*8 or count*(2+health/40)
 local travel=(entry.at-origin).Magnitude/math.max(30,route.speed)
 return(rewards.xp or 0)/math.max(1,8+work+travel),rewards.xp
end
local chosenLevel
local function choose()
 local level=state.profile()and state.profile().level
 if cfg.autoLevel and chosenLevel~=level then chosen=nil;chosenLevel=level end
 local all=candidates()
 if chosen and all[chosen.id]then chosen=all[chosen.id];return chosen end
 local _,_,r=character();local best,distance,bestScore
 if not r then return end
 for _,entry in pairs(all)do
  local d=(entry.at-r.Position).Magnitude
  local automatic=cfg.autoLevel or(mode=='rank'and rankRequest and rankRequest.automatic)
  local score=automatic and levelScore(entry,r.Position)or 0
  if automatic and score and(not bestScore or score>bestScore or(score==bestScore and entry.id<best.id))then best=entry;bestScore=score
  elseif not automatic and(not distance or d<distance)then best=entry;distance=d end
 end
 chosen=best;return best
end
local function questTargetMatch(q,id)
 if type(id)~='string'then return false end
 if quests.has_target then return quests.has_target(q,id)end
 if q.rescue==id or q.target==id then return true end
 for _,target in ipairs(q.targets or{})do if target.target==id then return true end end
 return false
end
local function nearestObjective(q)
 local _,_,r=character();if not r then return end
 local candidates={};local seen={}
 local function add(model,collect)
  if not seen[model]then candidates[#candidates+1]={model=model,collect=collect};seen[model]=true end
 end
 local folder=workspace:FindFirstChild(q.goal=='collect'and'quest_items'or(q.goal=='boss'and'bosses'or'quest_enemies'))
 if folder then for _,model in ipairs(folder:GetChildren())do add(model,q.goal=='collect')end end
 if q.goal=='boss'then for _,model in ipairs(Tags:GetTagged('boss'))do if model:IsA('Model')and model:IsDescendantOf(workspace)then add(model,false)end end end
 if q.rescue then
  local itemsFolder=workspace:FindFirstChild('quest_items')
  if itemsFolder then for _,model in ipairs(itemsFolder:GetChildren())do add(model,true)end end
 end
 local best,distance,bestCollect,bestPriority
 for _,entry in ipairs(candidates)do
  local object,collect=entry.model,entry.collect
  local owner=object:GetAttribute('mission_owner')or object:GetAttribute('owner')
  local shared=object:GetAttribute('mission_ally_'..player.UserId)==true
  local owned=q.goal=='boss'or owner==player.UserId or shared
  local id=object:GetAttribute(collect and'item'or(q.goal=='boss'and'boss'or'enemy'))
  local taggedItem=collect and Tags:HasTag(object,'quest_item')
  local matches=questTargetMatch(q,id)or(taggedItem and(owner==player.UserId)and(q.goal=='collect'or q.rescue~=nil))
  local h=object:FindFirstChildOfClass('Humanoid');local at=position(object)
  if owned and matches and at and(collect or(h and h.Health>0))then
   local d=(at-r.Position).Magnitude
   local priority=not collect and q.guard and id==q.guard and 0 or 1
   if not bestPriority or priority<bestPriority or(priority==bestPriority and d<distance)then best=object;distance=d;bestCollect=collect;bestPriority=priority end
  end
 end
 return best,bestCollect
end
local function farmCombatCall(callback)
 -- El menu sigue abierto; solo la llamada del farm omite el bloqueo de interfaz.
 local original=state.window;local owner=coroutine.running()
 state.window=function(...)
  if coroutine.running()==owner then return nil end
  return original(...)
 end
 local ok,result=pcall(callback)
 state.window=original
 if not ok then error(result,0)end
 return result
end
-- Lanzamiento nativo de tecnicas equipadas; un intento local no confirma ejecucion del servidor.
-- Avisos de drops: compara cantidades totales y omite el inventario inicial.
local dropWebhook={queue={},message='OFF',sent=0}
do
 local rarity=requireGame(RS.shared.config.rarity)
 local baseline;local lastPoll=0;local nextSend=0
 local transport=request or http_request or(syn and syn.request)
 function dropWebhook.validUrl(url)
  if type(url)~='string'then return false end
  local host,path=url:match('^https://([^/]+)(/[^?#]+)$')
  if host~='discord.com'and host~='discordapp.com'then return false end
  return path~=nil and(path:match('^/api/webhooks/%d+/[%w_%-]+$')~=nil or path:match('^/api/v%d+/webhooks/%d+/[%w_%-]+$')~=nil)
 end
 function dropWebhook.snapshot(profile)
  local totals={}
  for _,item in ipairs(profile.items or{})do
   local count=item.count or 1
   if type(item.id)=='string'and type(count)=='number'and count>0 then totals[item.id]=(totals[item.id]or 0)+count end
  end
  return totals
 end
 -- Ropa del catalogo nativo y espadas; materiales, llaves y otros tipos quedan fuera.
 function dropWebhook.allowedEquipment(item)
  if not item then return false end
  if item.category=='Outfits'then return true end
  return item.category=='Weapons'and item.kind=='Melee Weapon'and(item.id=='melee_kusanagi'or item.id=='melee_cleaversword'or item.id=='melee_samehada')
 end
 function dropWebhook.changes(before,after)
  local drops={};if not before then return drops end
  for id,count in pairs(after)do
   local delta=count-(before[id]or 0)
   local item=items.get(id);local grade=item and rarity.get(item.rarity)
   if delta>0 and dropWebhook.allowedEquipment(item)and grade and grade.order>=rarity.get('legendary').order then
    drops[#drops+1]={id=id,name=item.name or id,rarity=grade.label,count=delta,total=count}
   end
  end
  return drops
 end
 function dropWebhook.reset()dropWebhook.queue={};dropWebhook.testing=false;local profile=state.profile();baseline=profile and dropWebhook.snapshot(profile)or nil;nextSend=0 end
 table.insert(connections,RunService.Heartbeat:Connect(function()
  if os.clock()-lastPoll<.5 then return end;lastPoll=os.clock()
  local profile=state.profile();if not profile then baseline=nil;return end
  local totals=dropWebhook.snapshot(profile)
  if cfg.webhookEnabled and dropWebhook.validUrl(cfg.webhookUrl)then
   for _,drop in ipairs(dropWebhook.changes(baseline,totals))do
    local pending=dropWebhook.queue[drop.id]
    if pending then pending.count+=drop.count;pending.total=drop.total else dropWebhook.queue[drop.id]=drop end
   end
  end
  baseline=totals
  if dropWebhook.label then dropWebhook.label.Text=dropWebhook.message end
  if dropWebhook.button then dropWebhook.button.Text=cfg.webhookEnabled and'Notifications: ON'or'Notifications: OFF'end
 end))
 task.spawn(function()
  while alive do
   if(cfg.webhookEnabled or dropWebhook.testing)and dropWebhook.validUrl(cfg.webhookUrl)and os.clock()>=nextSend and next(dropWebhook.queue)then
    if type(transport)~='function'then dropWebhook.message='HTTP request unavailable';nextSend=os.clock()+30
    else
     local batch={};local embeds={}
     for id,drop in pairs(dropWebhook.queue)do
      batch[id]=drop;dropWebhook.queue[id]=nil
      embeds[#embeds+1]={title='Shinobi Origins',description=drop.simulation and'SIMULATION · No item was obtained.'or'Item Acquired!',color=10181046,fields={{name='Account Name',value=player.Name,inline=false},{name='Item Name',value=drop.name,inline=false},{name='Rarity',value=drop.rarity,inline=false}}}
      if #embeds>=10 then break end
     end
     local endpoint=cfg.webhookUrl
     local ok,response=pcall(transport,{Url=endpoint..'?wait=true',Method='POST',Headers={['Content-Type']='application/json'},Body=Http:JSONEncode({username='ZoK Hub',allowed_mentions={parse={}},embeds=embeds})})
     local status=ok and type(response)=='table'and tonumber(response.StatusCode)or 0
     if status>=200 and status<300 then dropWebhook.sent+=#embeds;dropWebhook.message='Sent · '..dropWebhook.sent;nextSend=os.clock()+2;if not next(dropWebhook.queue)then dropWebhook.testing=false end
     elseif alive and(cfg.webhookEnabled or dropWebhook.testing)and cfg.webhookUrl==endpoint then
      local retry=2
      if status==429 then
       local decoded,body=pcall(Http.JSONDecode,Http,response.Body or'')
       if decoded and type(body)=='table'then retry=math.clamp(tonumber(body.retry_after)or 2,1,300)end
      end
      for id,drop in pairs(batch)do
       drop.attempts=(drop.attempts or 0)+1
       if drop.attempts<4 then
        local pending=dropWebhook.queue[id]
        if pending then pending.count+=drop.count else dropWebhook.queue[id]=drop end
       end
      end
      dropWebhook.message=status>0 and('Discord HTTP '..status)or'Webhook connection failed';nextSend=os.clock()+retry
      if status==401 or status==403 or status==404 then cfg.webhookEnabled=false;dropWebhook.queue={};save()end
     end
    end
   end
   task.wait(.5)
  end
 end)
end
local skillCycle={index=0,last=0,message='OFF',casts=0,blocked={},count=0,history={},controller=requireGame(client.jutsus)}
-- Presets por cuenta y copia de seguridad del equipo usado antes del farm.
skillCycle.equipment={message='Ready',last=0,retryAfter=0}
do
 local eq=skillCycle.equipment
 function eq.capture()
  local p=state.profile();if not p then return end
  local book=state.rolls().element
  local snap={loadout={},outfit=p.outfit or'',cloak=p.cloak or'',weapon=p.weapon or'',bandana=p.bandana or'',looks=table.clone(p.looks or{}),bloodline=state.equipped_bloodline(),element=book.slots[book.selected],forms={}}
  for n=1,9 do snap.loadout[n]=p.loadout[n]or''end
  for _,key in ipairs({'modeCEnabled','modeZEnabled','modeCLevel','modeZLevel'})do snap.forms[key]=cfg[key]end
  return snap
 end
 function eq.preview(snap)
  local bar={};local clothes={}
  local function add(list,key,id,definition,icon,name)
   list[#list+1]={key=key,id=id or'',icon=icon or(definition and definition.icon)or'',name=name or(definition and definition.name)or id or'Empty'}
  end
  local loadout=snap and snap.loadout or{}
  local z=loadout[1]or'';add(bar,'Z',z,abilities.get(z))
  local c=snap and snap.bloodline or'';local mode=c~=''and modes.get(c)
  add(bar,'C',c,nil,c~=''and('bloodline/'..c)or'',mode and mode.name or(c~=''and c or'Empty'))
  add(bar,'1','melee',nil,'skill/combat','Melee')
  local weapon=snap and snap.weapon or'';add(bar,'2',weapon,items.get(weapon))
  for slot=2,8 do local id=loadout[slot]or'';add(bar,abilities.LOADOUT_KEYS[slot],id,abilities.get(id))end
  if snap then
   for _,key in ipairs({'outfit','cloak'})do local id=snap[key]or'';add(clothes,key=='outfit'and'Outfit'or'Cloak',id,items.get(id))end
   if snap.bandana and snap.bandana~=''then add(clothes,'Bandana',items.BANDANA,items.get(items.BANDANA))end
   for _,id in ipairs(snap.looks or{})do add(clothes,'Look',id,items.get(id))end
  end
  return bar,clothes
 end
 function eq.owned(p,id)
  if id==''then return true end
  for _,entry in ipairs(p.items or{})do if entry.id==id and(entry.count or 1)>0 then return true end end
  return p.outfit==id or p.cloak==id or p.weapon==id or table.find(p.looks or{},id)~=nil
 end
 function eq.validate(snap)
  local p=state.profile();if not p or type(snap)~='table'or type(snap.loadout)~='table'then return false,'Equipment unavailable'end
  for slot=1,9 do local id=snap.loadout[slot]
   if type(id)~='string'or #id>32 or(id~=''and(not abilities.get(id)or not table.find(p.learned or{},id)or not abilities.fits(slot,id)))then return false,'Unavailable skill in slot '..slot end
  end
  for _,key in ipairs({'outfit','cloak','weapon'})do
   local id=snap[key];if type(id)~='string'or(id~=''and(not items.get(id)or not eq.owned(p,id)))then return false,'Unavailable equipment: '..key end
  end
  if type(snap.looks)~='table'then return false,'Invalid cosmetics'end
  for _,id in ipairs(snap.looks or{})do if type(id)~='string'or not items.get(id)or not eq.owned(p,id)then return false,'Unavailable cosmetic'end end
  if type(snap.looks)~='table'or type(snap.forms)~='table'then return false,'Invalid equipment preset'end
  local rolls=state.rolls()
  if snap.bloodline and snap.bloodline~=''and not table.find(rolls.bloodline.slots,snap.bloodline)and not(rolls.bloodline.has_bag and table.find(rolls.bloodline.bag,snap.bloodline))then return false,'Bloodline no longer available'end
  if snap.element and snap.element~=''and not table.find(rolls.element.slots,snap.element)then return false,'Element no longer equipped'end
  if type(snap.bandana)~='string'or #snap.bandana>8 then return false,'Invalid bandana'end
  return true
 end
 function eq.operation(snap,p,rolls)
  if snap.bloodline and snap.bloodline~=''and state.equipped_bloodline()~=snap.bloodline then
   local slot=table.find(rolls.bloodline.slots,snap.bloodline)
   if slot then return 'roll_select',{kind='bloodline',slot=slot}end
   return 'equip_bloodline',snap.bloodline
  end
  if snap.element and snap.element~=''and rolls.element.slots[rolls.element.selected]~=snap.element then return 'roll_select',{kind='element',slot=table.find(rolls.element.slots,snap.element)}end
  for _,key in ipairs({'outfit','cloak','weapon'})do
   local wanted=snap[key]or'';local current=p[key]or''
   if current~=wanted then return 'item_action',{id=wanted~=''and wanted or current,action=key=='weapon'and'equip'or'equip_stats'}end
  end
  for _,id in ipairs(p.looks or{})do if not table.find(snap.looks or{},id)then return 'item_action',{id=id,action='equip'}end end
  for _,id in ipairs(snap.looks or{})do if not table.find(p.looks or{},id)then return 'item_action',{id=id,action='equip'}end end
  if(p.bandana or'')~=(snap.bandana or'')then return 'bandana_wear',{spot=snap.bandana or''}end
  for slot=1,8 do if(p.loadout[slot]or'')~=(snap.loadout[slot]or'')then return 'loadout_set',{slot=slot,ability=snap.loadout[slot]or''}end end
 end
 function eq.begin(snap,label,restore)
  local ok,why=eq.validate(snap);if not ok then eq.message=why;eq.retryAfter=os.clock()+20;return false end
  if eq.rotation then pcall(network.loadout_set.Fire,{slot=eq.rotation.slot,ability=snap.loadout[eq.rotation.slot]or''})end
  eq.target=snap;eq.label=label;eq.restoring=restore;eq.pending=nil;eq.rotation=nil;eq.started=os.clock();eq.message='Applying equipment';return true
 end
 function eq.backup()
  if not cfg.farmEquipment then cfg.farmEquipment=eq.capture();if cfg.farmEquipment then save()end end
  return cfg.farmEquipment~=nil
 end
 function eq.rotate(skill)
  local p=state.profile();if not p or eq.target then return false end
  local slot=abilities.fits(2,skill.id)and 2 or 3
  if p.loadout[slot]==skill.id then eq.rotation=nil;eq.message='Farm equipment active';return true end
  local pending=eq.rotation
  if pending then
   if os.clock()-pending.at<2 then return false end
   skillCycle.blocked[pending.id]=os.clock()+5;eq.rotation=nil;eq.message='Equip not confirmed · '..pending.id;return false
  end
  if not eq.backup()then return false end
  eq.rotation={id=skill.id,slot=slot,at=os.clock()}
  local ok=pcall(network.loadout_set.Fire,{slot=slot,ability=skill.id})
  if not ok then eq.rotation=nil;skillCycle.blocked[skill.id]=os.clock()+5 end
  eq.message='Equipping '..skill.id;return false
 end
 function eq.advance()
  local now=os.clock();if now-eq.last<.15 then return end;eq.last=now
  if not running and cfg.farmEquipment and not eq.target and now>=eq.retryAfter then eq.begin(cfg.farmEquipment,'Original equipment restored',true)end
  if not eq.target then if not running then eq.rotation=nil end;return end
  if skillCycle.controller.busy()or state.cast()or state.aiming()then eq.message='Waiting for skill to finish';return end
  local p=state.profile();if not p then return end
  local event,payload=eq.operation(eq.target,p,state.rolls())
  if not event then
   for key,value in pairs(eq.target.forms or{})do
    if(key=='modeCEnabled'or key=='modeZEnabled')and type(value)=='boolean'then cfg[key]=value
    elseif(key=='modeCLevel'or key=='modeZLevel')and type(value)=='number'then cfg[key]=math.clamp(math.floor(value),0,10)end
   end
   eq.message=eq.label or'Equipment loaded';if eq.restoring then cfg.farmEquipment=nil end
   eq.target=nil;eq.pending=nil;eq.restoring=nil;eq.retryAfter=0;save();return
  end
  local signature=event..Http:JSONEncode(payload)
  local pending=eq.pending
  if pending and pending.signature==signature then
   if now-pending.at<2 then return end
   if pending.tries>=3 or event=='item_action'then eq.message='Equipment not confirmed';eq.target=nil;eq.pending=nil;eq.retryAfter=now+20;return end
   pending.at=now;pending.tries+=1
  else eq.pending={signature=signature,at=now,tries=1}end
  local ok=pcall(network[event].Fire,payload)
  eq.message=ok and'Applying equipment'or'Equipment request failed'
 end
 function eq.flush()
  local snap=cfg.farmEquipment;if not snap then return end
  local p=state.profile();if not p then return end
  for slot=1,8 do if p.loadout[slot]~=snap.loadout[slot]then pcall(network.loadout_set.Fire,{slot=slot,ability=snap.loadout[slot]or''})end end
 end
 table.insert(connections,RunService.Heartbeat:Connect(function()
  local ok,err=pcall(eq.advance);if not ok then eq.message='Equipment update failed'end
  if eq.statusLabel then eq.statusLabel.Text=eq.message end
 end))
end
-- Solo ataques con dano configurado; omite vuelo, defensas y contraataques reactivos.
function skillCycle.offensive(id)
 if abilities.THROWABLES[id]then return true end
 if id=='counter_illusion'then return false end
 local definition=jutsus.get(id);if not definition then return false end
 local function damaging(t)
  for key,value in pairs(t)do
   if type(value)=='table'then if damaging(value)then return true end
   elseif type(value)=='number'and value>0 and(key=='damage'or key=='tick_damage'or key=='hit_damage'or key=='burst_damage'or key=='repeat_damage'or key=='damage_per_second'or key=='explode_damage')then return true end
  end
  return false
 end
 return damaging(definition)
end
-- Solo usa las habilidades equipadas en las teclas seleccionadas.
function skillCycle.collect(profile)
 local result={};local seen={}
 local equipped=state.skills()
 for slot,key in ipairs(abilities.LOADOUT_KEYS)do
  local skill=equipped[slot]
  if cfg.skills[key]and skill and not seen[skill.id]and skillCycle.offensive(skill.id)then
   seen[skill.id]=true;result[#result+1]=skill
  end
 end
 return result
end
-- Comprueba el modo real del personaje, no la habilidad aprendida ni la seleccion del menu.
function skillCycle.modeAllowed(id)
 local c=player.Character
 if id=='spirit_bomb'then
  local definition=jutsus.get(id)
  local requirement=definition and definition.spirit_bomb
  if not c or not requirement then return false end
  local form=c:GetAttribute(beast.FORM)
  local shape=beast.form_of(c)
  return(type(form)=='number'and form>=requirement.min_form and beast.is_kuromu(c))or(shape~=nil and shape.bomb==true)
 elseif id=='chakra_hands'then
  return c~=nil and beast.form_of(c)~=nil and beast.is_kuromu(c)==true
 elseif id=='sand_spikes'then
  local shape=c and beast.form_of(c)
  return shape~=nil and shape.block_skill==id
 elseif id=='sand_gale'then
  local shape=c and beast.form_of(c)
  return shape~=nil and c:GetAttribute(beast.KIND)==beast.SHUKAKO
 end
 return true
end
-- Elementos y bloodlines comparten el mismo turno; las armas arrojadizas son respaldo.
function skillCycle.priority(skill)return abilities.THROWABLES[skill.id]and 1 or 0 end
-- Sostiene solo canalizaciones, mediante el estado nativo de pulsacion mantenida.
skillCycle.hold={original=state.touch_held,active=false}
do
 local hold=skillCycle.hold
 function hold.duration(id)
  local definition=jutsus.get(id);if not definition then return 0 end
  if definition.fire_breath then local v=definition.fire_breath;return(v.fire_at_seconds or 0)+(v.max_hold_seconds or 0)end
  if definition.golden_blast then local v=definition.golden_blast;return(v.charge_seconds or 0)+(v.beam_max_seconds or 0)end
  for _,v in pairs(definition)do
   if type(v)=='table'and type(v.channel_seconds)=='number'and v.channel_seconds>0 then return(v.fire_at_seconds or v.windup_seconds or 0)+v.channel_seconds end
  end
  return 0
 end
 function hold.otherReady()
  local now=os.clock()
  if now<(hold.switchAt or math.huge)then return false end
  for _,skill in ipairs(skillCycle.collect(state.profile()))do
   if skill.id~=hold.id and skillCycle.modeAllowed(skill.id)and now>=(skillCycle.blocked[skill.id]or 0)and not state.held_cooldowns()[skill.id]and now>=(state.cooldowns()[skill.id]or 0)and state.player.chakra()>=state.skill_cost(skill)then return true end
  end
  return false
 end
 function hold.valid()
  if not hold.active or not alive or not running or not cfg.autoSkills or os.clock()>=hold.untilAt or farmAimTarget~=hold.target then return false end
  local _,h=character();local victim=hold.target and hold.target:FindFirstChildOfClass('Humanoid')
  if not h or h.Health<=0 or not victim or victim.Health<=0 then return false end
  if cfg.gameplayMode=='Legit'and route.ground.manual()then return false end
  if hold.otherReady()then return false end
  return true
 end
 function hold.begin(id)
  local seconds=hold.duration(id)
  hold.active=seconds>0;hold.id=id;hold.target=farmAimTarget;hold.untilAt=os.clock()+seconds
  local definition=jutsus.get(id)or{};local startup=0
  for _,v in pairs(definition)do if type(v)=='table'then startup=math.max(startup,v.fire_at_seconds or v.charge_seconds or v.windup_seconds or 0)end end
  hold.switchAt=os.clock()+math.min(seconds,startup+2)
 end
 hold.callback=function(...)
  if hold.valid()then return true end
  return hold.original and hold.original(...)or false
 end
 state.touch_held=hold.callback
 function hold.destroy()
  hold.active=false;hold.target=nil
  if state.touch_held==hold.callback then state.touch_held=hold.original end
 end
 table.insert(connections,RunService.Heartbeat:Connect(function()
  if hold.active and(not hold.valid()or(not state.cast()and not skillCycle.controller.busy()))then hold.active=false end
 end))
end
function skillCycle.ready(skill,now)
  return skillCycle.modeAllowed(skill.id)and now>=(skillCycle.blocked[skill.id]or 0)and not state.held_cooldowns()[skill.id]and now>=(state.cooldowns()[skill.id]or 0)and state.player.chakra()>=state.skill_cost(skill)
 end
function route.ground.hasSkill()
 local now=os.clock()
 if now<(skillCycle.checkAfter or 0)then return skillCycle.available end
 skillCycle.checkAfter=now+.08;skillCycle.available=false
 local profile=state.profile()
 if not profile then return false end
 for _,skill in ipairs(skillCycle.collect(profile))do
  if skillCycle.ready(skill,now)then skillCycle.available=true;return true end
 end
 return false
end
local function tryAutoSkill()
 if not cfg.autoSkills then skillCycle.pending=nil;skillCycle.message='OFF';return false end
 if cfg.gameplayMode=='Legit'and route.ground.phase~='skills'then return false end
 if not running or not farmAimTarget or not route.follow then skillCycle.message='Waiting for target';return false end
 local now=os.clock()
 if now-skillCycle.last<.05 or state.cast()or state.aiming()or chakra.charging()or travelModes.pending then return false end
 if skillCycle.controller.busy()then skillCycle.message='Finishing active skill';return false end
 local eq=skillCycle.equipment
 if eq.target then skillCycle.message=eq.message;return false end
 local profile=state.profile();if not profile then skillCycle.message='Waiting for skills';return false end
 local learned=skillCycle.collect(profile);skillCycle.count=#learned
 local function ready(skill)return skillCycle.ready(skill,now)end
 local pending=skillCycle.pending
 local eligible={};for _,skill in ipairs(learned)do eligible[skill.id]=true end
 if pending and(not ready(pending.skill)or not eligible[pending.skill.id])then
  if eq.rotation and eq.rotation.id==pending.skill.id then eq.rotation=nil end
  skillCycle.pending=nil;pending=nil
 end
 if not pending then
  for priority=0,1 do
   for _=1,#learned do
    skillCycle.index=skillCycle.index%#learned+1
    local skill=learned[skillCycle.index]
    if skillCycle.priority(skill)==priority and ready(skill)then
     pending={skill=skill,at=now,retries=0};skillCycle.pending=pending;break
    end
   end
   if pending then break end
  end
 end
 if not pending then skillCycle.message='Waiting for a ready damage skill';return false end
 local skill=pending.skill
 if not state.find_skill(skill.id)then skillCycle.pending=nil;return false end
 if combat.locked()then skillCycle.message='Waiting for melee recovery';return false end
 if cfg.gameplayMode=='Legit'then route.ground.prepareSkill()end
 if now<(pending.retryAt or 0)then return false end
 local accepted=farmCombatCall(function()
  if not skillCycle.modeAllowed(skill.id)then return false end
  if state.skill_gate and state.skill_gate(skill.id)=='refuse'then return false end
  skillCycle.hold.begin(skill.id)
  local ok,result=pcall(state.cast_through,skill.id,skill.id)
  if not ok or not result then skillCycle.hold.active=false end
  if not ok then error(result,0)end
  return result
 end)
 if accepted then
  skillCycle.last=now;skillCycle.casts+=1;skillCycle.history[skill.id]=(skillCycle.history[skill.id]or 0)+1
  skillCycle.blocked[skill.id]=now+state.skill_cooldown(skill);skillCycle.pending=nil
  skillCycle.message='Requested '..skill.id;return true
 end
 pending.retries+=1;pending.retryAt=now+.1;skillCycle.message='Preparing '..skill.id
 if pending.retries>=3 then skillCycle.blocked[skill.id]=now+1;skillCycle.pending=nil end
 return false
end
local function attackSelected()
 if skillCycle.equipment.target then return skillCycle.equipment.message end
 if cfg.gameplayMode=='Legit'then
  local _,_,root=character();local ground=route.ground
  if ground.manual()then return 'Player control'end
  if not root then return 'Waiting for character'end
  if ground.phase=='skills'and ground.skillRange(root)then
   ground.aim();if tryAutoSkill()then return skillCycle.message end;return 'Waiting for a ready skill'
  end
  if ground.phase~='melee'or not ground.inCombat(root)then return ground.status end
  -- Una habilidad pendiente de la fase anterior no debe bloquear los golpes.
  skillCycle.pending=nil
  ground.aim()
 end
 if state.cast()or state.aiming()then return 'Waiting for skill'end
 if cfg.gameplayMode~='Legit'and tryAutoSkill()then return skillCycle.message end
 if cfg.autoSkills and skillCycle.pending then return skillCycle.message end
 -- Susanoo usa su propio melee y el cliente rechaza equipar armas mientras esta activo.
 local transformedMelee=state.suzanu_on()
 if cfg.weaponSlot==2 and not transformedMelee then
  local profile=state.profile()
  if not profile or not profile.weapon or profile.weapon==''then return 'Equip a weapon for slot 2'end
  if not state.weapon_equipped()then farmCombatCall(combat.toggle_weapon)end
  if not state.weapon_equipped()then return 'Slot 2 weapon unavailable'end
 else
  if not state.melee_equipped()or state.weapon_equipped()then farmCombatCall(combat.toggle)end
  if not state.melee_equipped()or state.weapon_equipped()then return 'Equipping slot 1'end
 end
 if os.clock()-lastSwing>=(cfg.gameplayMode=='Legit'and(route.ground.swingInterval or .4)or .08)then
  lastSwing=os.clock();farmCombatCall(combat.attack)
  if cfg.gameplayMode=='Legit'then route.ground.swingInterval=.32+math.random()*.18 end
 end
 if transformedMelee and cfg.weaponSlot==2 then return 'Attacking with transformation melee'end
end
local function step()
 local _,h,r=character();if not r or not h or h.Health<=0 then stopMove();return 'Waiting for respawn'end
 if state.screen()~='game'then stopMove();return 'Enter the game to begin'end
 local active=state.quest();local q=active and active.id~=''and quests.get(active.id)
 if not q then
  local entry=choose()
  if not entry then stopMove();return cfg.autoLevel and'No level-appropriate missions available'or('No available '..cfg.rank..'-rank mission')end
  if not move(entry.at,8)then return 'Going to '..entry.quest.title end
  if os.clock()-requestAt>=4 then
   requestAt=os.clock()
   network.quest_talk.Fire(entry.id)
   task.wait(.25)
   if alive and running and not(state.quest().id~='')then network.quest_accept.Fire(entry.id)end
  end
  return 'Accepting '..entry.quest.title
 end
 chosen=nil
 if(active.progress or 0)>=(q.count or 1)then stopMove();return 'Waiting for mission reward'end
 local object,collect=nearestObjective(q)
 if not object then
  if typeof(active.area)=='Vector3'and not move(active.area,10)then return 'Going to mission area'end
  stopMove();return 'Waiting for mission targets'
 end
 local at=position(object)
 if collect then
  local prompt=object:FindFirstChildWhichIsA('ProximityPrompt',true)
  if not move(at,math.min(5,prompt and prompt.MaxActivationDistance or 5))then return 'Going to collect target'end
  if prompt and type(fireproximityprompt)=='function'and os.clock()-lastCollect>=math.max(1.5,prompt.HoldDuration+.5)then
   lastCollect=os.clock();fireproximityprompt(prompt)
  end
  return prompt and'Collecting target'or'Waiting for interaction'
 end
 if not hover(object)then return 'Moving to '..object.Name end
 local why=attackSelected();if why then return why end
 return q.title..' | '..tostring(active.progress or 0)..'/'..q.count
end
-- Jefes seleccionados. Conserva el objetivo mientras siga vivo.
local bossTarget
-- Cuenta regresiva con el reloj del servidor y los marcadores de cada guarida.
local function liveBossModels()
 local list,seen={},{}
 for _,model in ipairs(Tags:GetTagged('boss'))do if model:IsA('Model')and model:IsDescendantOf(workspace)then list[#list+1]=model;seen[model]=true end end
 local folder=workspace:FindFirstChild('bosses')
 if folder then for _,model in ipairs(folder:GetChildren())do if model:IsA('Model')and not seen[model]then list[#list+1]=model end end end
 return list
end
local function bossRoot(model)return model:FindFirstChild('HumanoidRootPart')or model.PrimaryPart end
local raidPreparation
local bossSpawnCache={}
local function bossSnapshot()
 local ready={}
 local ids=workspace:GetAttribute(quests.ALIVE_ATTRIBUTE or'bosses_alive')
 if type(ids)=='string'then for id in ids:gmatch('[^,]+')do ready[id:match('^%s*(.-)%s*$')]=true end end
 for _,model in ipairs(liveBossModels())do
  local id=model:GetAttribute('boss')
  local h=model:FindFirstChildOfClass('Humanoid')
  if id and h and h.Health>0 then ready[id]=true end
 end
 return ready
end
local function bossRespawn(boss,ready)
 if ready[boss.id]then bossSpawnCache[boss.id]=nil;return {ready=true,label='Ready',seconds=0}end
 if not boss.lair then
  local plan=raidPreparation and raidPreparation(boss.id)
  return {ready=false,label=plan and plan.label or'Raid · Waiting'}
 end
 local zones=workspace:FindFirstChild('quest_zones')
 local zone=zones and zones:FindFirstChild(boss.lair,true)
 if not zone then for _,candidate in ipairs(Tags:GetTagged('quest_spawn'))do if candidate.Name==boss.lair then zone=candidate;break end end end
 if not zone then
  local cached=bossSpawnCache[boss.id]
  if cached then
   local seconds=math.max(0,math.ceil(cached.at-workspace:GetServerTimeNow()))
   return {ready=false,label=seconds>0 and string.format('%02d:%02d',math.floor(seconds/60),seconds%60)or'Waiting for server',seconds=seconds,cached=true}
  end
  return {ready=false,label='Area not loaded'}
 end
 if zone:GetAttribute('active_boss')==boss.id then return {ready=true,label='Ready',seconds=0}end
 local at=zone:GetAttribute('boss_at')
 if type(at)~='number'then return {ready=false,label='No spawn data'}end
 if at>0 then bossSpawnCache[boss.id]={at=at}end
 local seconds=math.max(0,math.ceil(at-workspace:GetServerTimeNow()))
 if seconds==0 then return {ready=false,label='Waiting for spawn',seconds=0}end
 return {ready=false,label=string.format('%02d:%02d',math.floor(seconds/60),seconds%60),seconds=seconds}
end
local bossTimers={at=-math.huge,states={}}
local function updateBossTimers(force)
 if not force and os.clock()-bossTimers.at<.1 then return end
 bossTimers.at=os.clock();local ready=bossSnapshot()
 for _,boss in ipairs(bossCatalog)do bossTimers.states[boss.id]=bossRespawn(boss,ready)end
end
local function validBoss(object)
 if not object or not object:IsDescendantOf(workspace)then return false end
 local id=object:GetAttribute('boss')
 if id=='kuromu'or id=='shukako'then
  local profile=state.profile()
  if not profile or (profile.level or 0)<(id=='kuromu'and kuromuRaid or shukakoRaid).QUEST.level then return false end
 end
 local missions=bossTimers.missions
 if cfg.bossAutoQuest and missions and os.clock()<(missions.blocked[id]or 0)and (state.quest()or{}).id~=id then return false end
 local h=object:FindFirstChildOfClass('Humanoid')
 return cfg.bossSelection[object:GetAttribute('boss')]==true and h~=nil and h.Health>0 and bossRoot(object)~=nil
end
local function selectBoss()
 local active=state.quest()or{};local definition=active.id and active.id~=''and quests.get(active.id)
 local models
 if cfg.bossAutoQuest and definition and definition.goal=='boss'then
  if validBoss(bossTarget) and questTargetMatch(definition,bossTarget:GetAttribute('boss'))then return bossTarget end
  models=liveBossModels()
  for _,object in ipairs(models)do if validBoss(object)and questTargetMatch(definition,object:GetAttribute('boss'))then bossTarget=object;return object end end
 end
 if validBoss(bossTarget)then return bossTarget end
 bossTarget=nil
 local _,_,root=character();local distance
 if not root then return end
 for _,object in ipairs(models or liveBossModels())do if validBoss(object)then
  local d=(bossRoot(object).Position-root.Position).Magnitude
  if not distance or d<distance then bossTarget=object;distance=d end
 end end
 return bossTarget
end
-- Invocaciones: usa las misiones originales y confirma el gasto antes de repetir.
local raidDefinitions={
 kuromu={config=kuromuRaid.QUEST,flag='kuromu_quest',accept='kuromu_accept',deliver='kuromu_deliver',item='chakra_kuromu',prerequisite='fox_ninja'},
 shukako={config=shukakoRaid.QUEST,flag='shukako_quest',accept='shukako_accept',prerequisite=shukakoRaid.SAARA}
}
local raidSession=env.ZoKShinobiRaids
if not raidSession or raidSession.jobId~=game.JobId or raidSession.userId~=player.UserId then
 raidSession={jobId=game.JobId,userId=player.UserId,cycles={},lastAction=0};env.ZoKShinobiRaids=raidSession
end
local raidFocus
local function raidOwned(profile,id)
 local count=0;for _,item in ipairs(profile.items or{})do if item.id==id then count+=item.count or 1 end end;return count
end
local function liveBossId(id)
 for _,model in ipairs(liveBossModels())do
  local h=model:FindFirstChildOfClass('Humanoid')
  if model:GetAttribute('boss')==id and h and h.Health>0 and bossRoot(model)then return model end
 end
end
local function raidAwake(id,model)
 if model then return true end
 local list=workspace:GetAttribute(quests.ALIVE_ATTRIBUTE or'bosses_alive')
 if type(list)=='string'then for value in list:gmatch('[^,]+')do if value:match('^%s*(.-)%s*$')==id then return true end end end
 if id=='kuromu'then local gate=kuromuRaid.map_part(kuromuRaid.GATE);return gate and gate:GetAttribute('open')==true or false end
 return false
end
local function raidPlan(id,profile,rank,awake,cycle,now)
 local definition=raidDefinitions[id]
 if not definition then return {kind='blocked',label='Raid unavailable'}end
 local needed=definition.config.level
 if profile.level<needed then return {kind='level',label='Requires Lv '..needed}end
 if awake then return {kind='spawn',label='Raid awake'}end
 if cycle and cycle.payment then return {kind='payment',label='Paid · Waiting for spawn'}end
 if not cfg.bossAutoQuest then return {kind='passive',label='Waiting for active raid · Auto Quest OFF'}end
 if not rank then return {kind='passive',label='Waiting for raid data'}end
 if id=='kuromu'then
  if not rank.kuromu_quest then return {kind='accept',label='Accept Kuromu mission'}end
  if raidOwned(profile,definition.item)>0 then return {kind='deliver',label='Ready · Pay Kuromu Chakra'}end
  return {kind='prerequisite',boss=definition.prerequisite,label='Get Kuromu Chakra from Zaruto'}
 end
 if rank.shukako_quest then return {kind='prerequisite',boss=definition.prerequisite,label='Defeat Saara to awaken Shukako'}end
 local seconds=math.max(0,math.ceil((rank.shukako_ready_at or 0)-now))
 if seconds>0 then return {kind='cooldown',label=string.format('Raid %02d:%02d',math.floor(seconds/60),seconds%60),seconds=seconds}end
 return {kind='accept',label='Ready · Start Saara mission'}
end
-- El estado del servidor prevalece sobre referencias de jefes destruidos.
local function reconcileRaid(id,rank,cycle,now)
 local model=liveBossId(id)
 local awake=raidAwake(id,model)
 if awake then
  cycle.seenAlive=true;cycle.absentSince=nil
  if model then cycle.health=model:FindFirstChildOfClass('Humanoid')end
  return true
 end
 if not cycle.seenAlive then return false end
 local finished=cycle.health and cycle.health.Health<=0
 if id=='shukako'and rank and rank.shukako_quest then finished=true end
 local list=workspace:GetAttribute(quests.ALIVE_ATTRIBUTE or'bosses_alive')
 if type(list)=='string'then
  cycle.absentSince=cycle.absentSince or now
  if now-cycle.absentSince>=3 then finished=true end
 end
 if id=='kuromu'then
  local gate=kuromuRaid.map_part(kuromuRaid.GATE)
  finished=finished or(gate~=nil and gate:GetAttribute('open')==false)
 end
 if not finished then return true end -- Sin confirmacion no se confunde streaming con derrota.
 cycle.seenAlive=false;cycle.health=nil;cycle.absentSince=nil
 cycle.payment=nil;cycle.lastUsed=now
 if raidFocus==id then raidFocus=nil end
 return false
end
raidPreparation=function(id)
 local profile=state.profile();if not profile then return end
 local rank=state.rank();local now=workspace:GetServerTimeNow()
 local cycle=raidSession.cycles[id]or{lastUsed=0};raidSession.cycles[id]=cycle
 return raidPlan(id,profile,rank,reconcileRaid(id,rank,cycle,now),cycle,now)
end
local function raidPoint(definition)
 local marker=workspace:FindFirstChild(definition.config.marker,true)
 local at=marker and position(marker)
 if at then return at end
 local marks=RS:FindFirstChild('compass_marks')
 local entry=marks and marks:FindFirstChild(definition.config.name)
 local point=entry and entry:GetAttribute('position')
 if typeof(point)=='Vector3' then return point end
 local npcs=workspace:FindFirstChild('rank_npcs');local npc=npcs and npcs:FindFirstChild(definition.config.name)
 return npc and position(npc)
end
function bossTimers.areaGoal(at)
 if cfg.gameplayMode=='Legit'then return at end
 return at+Vector3.new(0,cfg.distance,0)
end
local function raidFight(model,prerequisite)
 -- Aceptar la mision de Zaruto cancela la de Kuromu, incluso con ambos marcados.
 if not prerequisite then
  local wait=bossTimers.missions.ensure(model);if wait then return wait end
 end
 if not hover(model)then return 'Moving to '..model.Name end
 bossTimers.observe(model)
 local why=attackSelected();return why or('Raid combat · '..model.Name)
end
local function approachBossArea(id)
 local metadata=bossById[id];if not metadata or not metadata.lair then return false end
 local zones=workspace:FindFirstChild('quest_zones');local zone=zones and zones:FindFirstChild(metadata.lair,true)
 if not zone then for _,entry in ipairs(Tags:GetTagged('quest_spawn'))do if entry.Name==metadata.lair then zone=entry;break end end end
 local at=zone and position(zone)
 local spawnAt=zone and zone:GetAttribute('boss_at')
 if type(spawnAt)=='number'and spawnAt>workspace:GetServerTimeNow()then
  local seconds=math.ceil(spawnAt-workspace:GetServerTimeNow())
  return false,metadata.name..' respawn '..string.format('%02d:%02d',math.floor(seconds/60),seconds%60)
 end
 if at then move(bossTimers.areaGoal(at),12);return true end
 return false
end
local function selectedRaidStep()
 local profile=state.profile();if not profile then return nil,'Waiting for profile'end
 local now=workspace:GetServerTimeNow();local offers={};local notice
 for id,definition in pairs(raidDefinitions)do if cfg.bossSelection[id]then
  local cycle=raidSession.cycles[id]or{lastUsed=0};raidSession.cycles[id]=cycle
  local rank=state.rank()
  local awake=reconcileRaid(id,rank,cycle,now)
  local plan=raidPlan(id,profile,rank,awake,cycle,now)
  if plan.kind=='level'or plan.kind=='cooldown'or plan.kind=='passive'then notice=notice or plan.label
  else offers[#offers+1]={id=id,definition=definition,cycle=cycle,plan=plan}end
 end end
 table.sort(offers,function(a,b)
  if(a.plan.kind=='spawn')~=(b.plan.kind=='spawn')then return a.plan.kind=='spawn'end
  if(a.id==raidFocus)~=(b.id==raidFocus)then return a.id==raidFocus end
  if a.cycle.lastUsed~=b.cycle.lastUsed then return a.cycle.lastUsed<b.cycle.lastUsed end
  return a.id<b.id
 end)
 for _,offer in ipairs(offers)do
  local id,definition,cycle,plan=offer.id,offer.definition,offer.cycle,offer.plan
  if plan.kind=='spawn'then
   local model=liveBossId(id)
   if model then raidFocus=id;bossTarget=model;return raidFight(model)end
   local arena=id=='shukako'and shukakoRaid.arena_model()
   local at=arena and position(arena)or raidPoint(definition)
   if at then move(at,10)end
   return 'Raid awake · Waiting for '..id..' to load'
  elseif plan.kind=='payment'then
   local payment=cycle.payment
   if raidOwned(profile,definition.item)<payment.before then payment.consumed=true end
   local label=payment.consumed and'Kuromu Chakra paid · Waiting for raid'or'Waiting for payment confirmation'
   if now-payment.at>30 then
    if payment.consumed then label='Paid; spawn not confirmed · Duplicate payment blocked'
    else cycle.payment=nil;cycle.retryAt=now+10;raidFocus=nil;notice=label;continue end
   end
   if not cfg.bossAutoQuest then notice=notice or label;continue end
   raidFocus=id;return label
  elseif plan.kind=='prerequisite'then
   local prerequisite=liveBossId(plan.boss)
   if prerequisite then raidFocus=id;return plan.label..' | '..raidFight(prerequisite,true)end
   local approaching,waitReason=approachBossArea(plan.boss)
   if approaching then raidFocus=id;return plan.label..' | Waiting for prerequisite boss'end
   notice=notice or waitReason or(plan.label..' · Area not loaded')
  else
   if now<(cycle.retryAt or 0)then notice=notice or'Waiting before raid retry';continue end
   local at=raidPoint(definition)
   if not at then notice=notice or('Raid NPC not loaded: '..definition.config.name);continue end
   raidFocus=id
   if not move(at,10)then return 'Going to '..definition.config.name end
   if os.clock()-raidSession.lastAction<3 then return 'Waiting for raid mission confirmation'end
   raidSession.lastAction=os.clock();cycle.lastUsed=now
   if plan.kind=='deliver'then
    cycle.payment={at=now,before=raidOwned(profile,definition.item),consumed=false}
    local ok,err=pcall(network.rank_action.Fire,definition.deliver)
    if not ok then cycle.payment=nil;cycle.retryAt=now+10;return 'Raid payment error: '..tostring(err)end
    return 'Delivering Kuromu Chakra · Waiting for server'
   end
   network.rank_action.Fire(definition.accept)
   return 'Requesting '..definition.config.name..' mission'
  end
 end
 return nil,notice
end
-- Auto Boss acepta la mision nativa correspondiente antes de iniciar el combate.
bossTimers.missions={blocked={},accepted=0,message='Ready'}
do
 local missions=bossTimers.missions
 function missions.definition(id)
  if quests.boss_quest then local q=quests.boss_quest(id);if q then return q end end
  for _,q in ipairs(quests.LIST)do if q.goal=='boss'and questTargetMatch(q,id)then return q end end
 end
 function missions.plan(q,active,level,offered)
  if not q then return 'none'end
  if active and active.id==q.id then return(active.progress or 0)>=(q.count or 1)and'reward'or'ready'end
  if level<(q.level or 1)or not offered then return 'unavailable'end
  if active and active.id~=''then return 'replace'end
  return 'accept'
 end
 function missions.giver(q)
  for _,entry in ipairs(givers.list())do if entry.quest==q.id and typeof(entry.at)=='Vector3' then return{id=entry.id,at=entry.at}end end
  for _,npc in ipairs(Tags:GetTagged('quest_giver'))do
   local id=npc:GetAttribute('giver_id');local at=position(npc)
   if npc:GetAttribute('quest')==q.id and type(id)=='number'and at and not npc:GetAttribute('leaving')then return{id=id,at=at}end
  end
 end
 function missions.ensure(enemy)
  if mode~='boss'or not cfg.bossAutoQuest then return end
  local id=enemy:GetAttribute('boss');local q=missions.definition(id)
  local profile=state.profile();if not profile then stopMove();return 'Waiting for mission profile'end
  local active=state.quest()or{id=''};local plan=missions.plan(q,active,profile.level,q and(not quests.offered or quests.offered(q)))
  missions.boss=id;missions.quest=q and q.id or nil
  if plan=='none'or plan=='unavailable'then missions.message=plan=='none'and'No native mission for this boss'or'Boss mission unavailable here';return end
  if plan=='ready'then
   if missions.confirmed~=active.id then missions.accepted+=1;missions.confirmed=active.id end
   missions.pending=nil;missions.blocked[id]=nil;missions.rewardSince=nil;missions.message='Mission active · '..q.title;return
  end
  if plan=='reward'then
   if missions.rewardId~=active.id or not missions.rewardSince then missions.rewardId=active.id;missions.rewardSince=os.clock()end
   if os.clock()-missions.rewardSince>=2 then missions.message='Reward pending';return end
   stopMove();missions.message='Waiting for boss mission reward';return missions.message
  end
  local now=os.clock();missions.confirmed=nil
  if plan=='replace'then
   local previous=quests.get(active.id)
   if previous and(active.progress or 0)>=(previous.count or 1)then
    if missions.rewardId~=active.id or not missions.rewardSince then missions.rewardId=active.id;missions.rewardSince=now end
    if now-(missions.rewardSince or now)<2 then stopMove();missions.message='Waiting for previous mission reward';return missions.message end
   end
   -- El boton nativo de aceptar ya reemplaza la mision anterior; no hace falta abandonarla primero.
  end
  if now<(missions.blocked[id]or 0)then missions.message='Mission retry deferred';return end
  local entry=missions.giver(q)
  if not entry then stopMove();missions.blocked[id]=now+3;missions.message='Quest NPC unavailable · '..q.title;return missions.message end
  if not move(entry.at,math.max(3,math.min(8,(quests.TALK_DISTANCE or 10)-2)))then missions.message='Going to '..q.title..' quest NPC';return missions.message end
  local pending=missions.pending
  if not pending or pending.quest~=q.id or pending.giver~=entry.id then pending={quest=q.id,giver=entry.id,stage='talk',tries=0,at=-math.huge};missions.pending=pending end
  if pending.stage=='talk'then
   if pending.tries>=3 then
    missions.blocked[id]=now+3;missions.pending=nil;missions.message='Boss mission not confirmed · Trying another boss';return missions.message
   end
   pending.tries+=1;pending.stage='accept';pending.at=now;network.quest_talk.Fire(entry.id)
  elseif pending.stage=='accept'and now-pending.at>=.25 then
   if running and mode=='boss'and (state.quest()or{}).id~=q.id then network.quest_accept.Fire(entry.id)end
   pending.stage='wait';pending.at=now
  elseif pending.stage=='wait'and now-pending.at>=2 then pending.stage='talk'end
  missions.message='Accepting '..q.title..' mission';return missions.message
 end
end
-- Mide vida observada. Desaparecer del mapa no equivale a una derrota.
function bossTimers.clearWatch()
 if bossTimers.watch then bossTimers.watch:Disconnect();bossTimers.watch=nil end
 bossTimers.focus=nil
end
function bossTimers.observe(enemy)
 local h=enemy:FindFirstChildOfClass('Humanoid')
 if not h or h.Health<=0 then return end
 local now=os.clock()
 if bossTimers.focus~=h then
  bossTimers.clearWatch()
  bossTimers.focus=h;bossTimers.started=now;bossTimers.lastDrop=now
  local id=enemy:GetAttribute('boss')
  bossTimers.watch=h.HealthChanged:Connect(function(value)
   if value>0 or bossTimers.focus~=h then return end
   if alive and running and mode=='boss' then
    bossTimers.lastResult={id=id,seconds=math.floor((os.clock()-now)*10)/10,gameplayMode=cfg.gameplayMode,autoQuest=cfg.bossAutoQuest}
    bossTimers.observed=(bossTimers.observed or 0)+1
   end
   bossTimers.clearWatch()
  end)
 elseif h.Health<bossTimers.hp then bossTimers.lastDrop=now end
 bossTimers.hp=h.Health
 local pct=math.clamp(math.ceil(h.Health*100/math.max(1,h.MaxHealth)),0,100)
 bossTimers.readout=('%s   %d%% HP   %.0fs'):format(enemy.Name,pct,now-bossTimers.started)
 if now-bossTimers.lastDrop>=6 then bossTimers.readout..='   /   No HP change' end
end
local function bossStep()
 bossTimers.readout=nil
 local _,h=character()
 if not h or h.Health<=0 then bossTimers.clearWatch();bossTarget=nil;stopMove();return 'Waiting for respawn'end
 if state.screen()~='game'then stopMove();return 'Enter the game to begin'end
 if next(cfg.bossSelection)==nil then stopMove();return 'Select one or more bosses'end
 local raidNotice
 if not validBoss(bossTarget)then
  if bossTarget then bossTarget=nil;skillCycle.pending=nil;skillCycle.checkAfter=0;stopMove()end
  local raidMessage;raidMessage,raidNotice=selectedRaidStep()
  if raidMessage then return raidMessage end
 end
 local enemy=selectBoss()
 if not enemy then
  -- Acerca al personaje a un jefe disponible cuya zona aun no esta cargada.
  local zones=workspace:FindFirstChild('quest_zones');local _,_,root=character();local nearest,distance
  if zones and root then for _,zone in ipairs(zones:GetChildren())do
   local id=zone:GetAttribute('active_boss');local at=position(zone);local spawnAt=zone:GetAttribute('boss_at')
   if cfg.bossSelection[id]==true and at and (not cfg.bossAutoQuest or os.clock()>=(bossTimers.missions.blocked[id]or 0))and (not spawnAt or type(spawnAt)=='number'and spawnAt<=workspace:GetServerTimeNow())then
    local d=(at-root.Position).Magnitude;if not distance or d<distance then nearest=at;distance=d end
   end
  end end
  if nearest and not move(bossTimers.areaGoal(nearest),15)then return 'Going to selected boss area'end
  stopMove();return raidNotice or'Waiting for selected bosses to respawn'
 end
 local missionWait=bossTimers.missions.ensure(enemy);if missionWait then return missionWait end
 if not hover(enemy)then return 'Moving to '..enemy.Name end
 bossTimers.observe(enemy)
 local why=attackSelected();if why then return why end
 local health=enemy:FindFirstChildOfClass('Humanoid')
 if not health or health.Health<=0 then return 'Checking boss status'end
 return 'Melee'
end
-- Ascensos: solo cuentan los requisitos confirmados por el juego.
local function rankPlan(progress,profile,goal)
 local nextRank=ninjaRank.next(progress.rank)
 if not nextRank then return {kind='done',rank=progress.rank}end
 if progress.rank=='academy'then return {kind='academy',nextRank=nextRank.id}end
 local required=nextRank.requirement
 if not required then return {kind='blocked',message='Rank requirements unavailable'}end
 local plan={nextRank=nextRank.id,name=nextRank.name,missingLevel=math.max(0,(required.level or 1)-profile.level),missingMissions=math.max(0,(required.missions or 0)-(progress.missions or 0)),letters={}}
 for index,letter in ipairs(ninjaRank.LETTERS)do
  local missing=math.max(0,((required.letters or{})[letter]or 0)-((progress.letters or{})[index]or 0))
  if missing>0 then
   plan.letters[letter]=missing
   if not plan.letter then plan.letter=letter;plan.remaining=missing end
  end
 end
 if plan.letter then
  if profile.level>=(quests.rank(plan.letter).level or 1)then plan.kind='missions'else plan.kind='level'end
 elseif plan.missingLevel>0 then plan.kind='level'
 elseif plan.missingMissions>0 then plan.kind='missions';plan.letter='F';plan.remaining=plan.missingMissions
 else
  for id,amount in pairs(required.items or{})do
   local owned=0;for _,item in ipairs(profile.items or{})do if item.id==id then owned+=item.count or 1 end end
   if owned<amount then plan.kind='item';plan.item=id;plan.remaining=amount-owned;return plan end
  end
  for _,trial in ipairs(required.trials or{})do if not table.find(progress.trials or{},trial)then plan.kind='trial';plan.trial=trial;return plan end end
  plan.kind='promote'
 end
 return plan
end
local rankActionAt=-math.huge
local function rankAction(marker,action)
 local object=workspace:FindFirstChild(marker,true)
 local at=object and position(object)
 if not at then stopMove();return 'Waiting for NPC: '..marker end
 if not move(at,math.min(10,ninjaRank.TALK_REACH-2))then return 'Going to '..marker end
 if os.clock()-rankActionAt>=3 then rankActionAt=os.clock();network.rank_action.Fire(action)end
 return 'Waiting for server: '..action
end
local function taskFight(enemy)
 if not hover(enemy)then return 'Approaching '..enemy.Name end
 local why=attackSelected();return why or('Fighting '..enemy.Name)
end
local function escortStep(progress)
 local steps=ninjaRank.TASKS.hokage_escort.steps
 local current=steps[progress.step]
 if current and current.id=='talk'then return rankAction(ninjaRank.ESCORT.marker,'escort_finish')end
 local builder
 local npcs=workspace:FindFirstChild('rank_npcs')
 for _,folder in ipairs({npcs,workspace})do if folder then for _,npc in ipairs(folder:GetChildren())do
  if npc:IsA('Model')and npc.Name==ninjaRank.ESCORT.builder.name and npc:GetAttribute('owner')==player.UserId then builder=npc;break end
 end end end
 if not builder then
  if typeof(progress.target)=='Vector3'then move(progress.target,8)else move(ninjaRank.ESCORT.start,8)end
  return 'Looking for the builder'
 end
 local at=position(builder)
 local enemies=workspace:FindFirstChild('quest_enemies')
 if enemies then for _,enemy in ipairs(enemies:GetChildren())do
  local h=enemy:FindFirstChildOfClass('Humanoid');local owner=enemy:GetAttribute('owner')or enemy:GetAttribute('mission_owner')
  if enemy.Name==ninjaRank.ESCORT.enemy.name and owner==player.UserId and h and h.Health>0 and(position(enemy)-at).Magnitude<=12 then return taskFight(enemy)end
 end end
 move(at+Vector3.new(0,4,0),4)
 return 'Escorting builder | '..tostring(progress.progress or 0)..'/100'
end
local function autoRankStep()
 local _,h=character();if not h or h.Health<=0 then stopMove();return 'Waiting for respawn'end
 if state.screen()~='game'then stopMove();return 'Enter the game to begin'end
 local progress=state.rank();local profile=state.profile();if not profile then return 'Waiting for profile'end
 local plan=rankPlan(progress,profile,rankGoal)
 if plan.kind=='done'then running=false;rankRequest=nil;stopMove();return 'Maximum rank reached: '..progress.rank end
 if progress.task=='hokage_escort'then return escortStep(progress)end
 if plan.kind=='missions'or plan.kind=='level'then
  local request={letter=plan.letter,automatic=plan.kind=='level'}
  if not rankRequest or rankRequest.letter~=request.letter or rankRequest.automatic~=request.automatic then chosen=nil end
  rankRequest=request
  local detail=step()
  return(plan.kind=='level'and('Level requirement: '..plan.missingLevel..' remaining')or(plan.letter..' missions: '..tostring(plan.remaining)..' remaining'))..' | '..detail
 end
 rankRequest=nil
 -- Termina la mision pendiente antes de comenzar el examen.
 if state.quest().id~=''then return step()end
 if plan.kind=='promote'then return rankAction(ninjaRank.HOKAGE.marker,'rank_promote')end
 if plan.kind=='trial'and plan.trial=='hokage_escort'then return rankAction(ninjaRank.HOKAGE.marker,'escort_start')end
 if plan.kind=='trial'and plan.trial=='anbu_kill'then stopMove();return 'ANBO trial: defeat a player above level '..ninjaRank.ANBU_KILL_LEVEL end
 if plan.kind=='trial'and plan.trial=='beast'then
  for _,object in ipairs(workspace:GetDescendants())do
   if object:IsA('Model')and object.Name:lower():find('kuromu')then
    local health=object:FindFirstChildOfClass('Humanoid')
    if health and health.Health>0 and object:FindFirstChild('HumanoidRootPart')then return taskFight(object)end
   end
  end
  stopMove();return 'Waiting for Kuromu trial boss'
 end
 if plan.kind=='academy'then stopMove();return 'Complete the Academy Exam with the Academy Master first'end
 stopMove();return plan.kind=='item'and('Required item: '..plan.item..' | '..plan.remaining..' missing')or(plan.message or'Rank requirement needs attention')
end
-- Cadena de Tony Uch: entrenamiento, marcas contra Rogue Uch y duelo final.
local tony={button=nil,lastAction=-math.huge,lastForm=-math.huge,bloodline=nil,completed=false}
do
 local config=requireGame(RS.shared.config.suzanu)
 local mastery=requireGame(RS.shared.config.mastery)
 tony.release=function()if tony.chargeAt then tony.chargeAt=nil;network.mode_charge.Fire(false)end end
 local function plan(input)
  if not input.supported then return 'bloodline'end
  if input.mastery<config.QUEST.mastery then return 'mastery'end
  if input.stage>=config.MAX_STAGE then return 'done'end
  if input.game then return 'game'end
  if input.stage<1 then return input.rest>0 and'rest'or'train'end
  if input.hunt<config.HUNT.need then return 'hunt'end
  if input.fighting then return 'fight'end
  if not input.shown then return 'form'end
  return 'challenge'
 end
 local function snapshot()
  local c=player.Character;local profile=state.profile();local bloodline=state.equipped_bloodline()
  return {supported=config.SPEC[bloodline]~=nil,bloodline=bloodline,mastery=mastery.level(state.mastery_xp(bloodline)),stage=c and(c:GetAttribute(config.STAGE)or 0)or 0,hunt=player:GetAttribute(config.HUNT_ATTRIBUTE)or 0,sessions=player:GetAttribute(config.SESSIONS_ATTRIBUTE)or 0,paid=player:GetAttribute(config.PAID_ATTRIBUTE)==true,game=player:GetAttribute(config.GAME_ATTRIBUTE)~=nil,fighting=player:GetAttribute(config.FIGHT_ATTRIBUTE)==true,shown=c and config.tier_of(c)~='none'or false,rest=math.max(0,(player:GetAttribute(config.NEXT_ATTRIBUTE)or 0)-workspace:GetServerTimeNow()),money=profile and profile.ryo or 0}
 end
 local function action(name)
  local at=raidPoint({config=config.QUEST})
  if not at then stopMove();return 'Waiting for Tony Uch'end
  if not move(at,math.max(2,ninjaRank.TALK_REACH-3))then return 'Going to Tony Uch'end
  -- El servidor confirma el pago y cada etapa antes de aceptar otro intento.
  if os.clock()-tony.lastAction>=3 then tony.lastAction=os.clock();network.rank_action.Fire(name)end
  return 'Tony Uch: '..name
 end
 local function opponent()
  local result,best;local _,_,root=character();if not root then return end
  local seen={}
  local function consider(model)
   if seen[model]or not model:IsA('Model')then return end;seen[model]=true
   if not string.find(string.lower(model.Name),'tony',1,true)then return end
   local h=model:FindFirstChildOfClass('Humanoid');local r=model:FindFirstChild('HumanoidRootPart')or model.PrimaryPart
   local owner=model:GetAttribute('owner')or model:GetAttribute('mission_owner')
   if not r or not h or h.Health<=0 or(owner and owner~=player.UserId)then return end
   local distance=(r.Position-root.Position).Magnitude
   if not best or distance<best then result=model;best=distance end
  end
  for _,name in ipairs({'quest_enemies','bosses','enemies'})do local folder=workspace:FindFirstChild(name);for _,model in ipairs(folder and folder:GetChildren()or{})do consider(model)end end
  for _,model in ipairs(Tags:GetTagged('boss'))do consider(model)end
  return result
 end
 local function stepTony()
  local _,h=character();if not h or h.Health<=0 then stopMove();return 'Tony Uch: waiting for respawn'end
  if state.screen()~='game'then stopMove();return 'Enter the game to begin'end
  local info=snapshot();local stage=plan(info)
  if stage=='done'then running=false;cfg.autoSusanoo=false;save();tony.completed=true;tony.release();releaseModeCharge();stopMove();return 'Susanoo unlocked'end
  if stage=='bloodline'then stopMove();return 'Select an Akuma bloodline'end
  if stage=='mastery'then return 'Akuma mastery '..info.mastery..'/'..config.QUEST.mastery..' | '..step()end
  if stage=='game'then stopMove();return 'Tony Uch training | '..info.sessions..'/'..config.GAME.sessions end
  if stage=='rest'then stopMove();return 'Tony Uch rest: '..math.ceil(info.rest)..'s'end
  if stage=='train'then
   if not info.paid and info.money<config.QUEST.price then stopMove();return 'Tony Uch requires '..config.QUEST.price..' Ryo'end
   return action('suzanu_train')
  end
  if stage=='hunt'then
   if state.quest().id~=config.HUNT.quest then return action('suzanu_hunt')end
   return 'Mangekyou marks '..info.hunt..'/'..config.HUNT.need..' | '..step()
  end
  if stage=='form'then
   local at=raidPoint({config=config.QUEST})
   if not at then stopMove();return 'Waiting for Tony Uch'end
   if not move(at,math.max(2,ninjaRank.TALK_REACH-3))then return 'Going to Tony Uch before activating rib cage'end
   stopMove();local locked=state.tomoe_locked(2)
   if locked then return locked end
   if os.clock()-tony.lastForm>=3 and not chakra.charging()then
    tony.lastForm=os.clock();tony.chargeAt=tony.lastForm;local request=tony.chargeAt
    network.mode_target.Fire(2)
    task.delay(1.4,function()if tony.chargeAt==request then tony.release()end end)
   end
   return 'Activating rib cage for Tony Uch'
  end
  if stage=='challenge'then return action('suzanu_fight')end
  if stage=='fight'then
   local enemy=opponent()
   if enemy then return taskFight(enemy)end
   local zones=workspace:FindFirstChild('quest_zones');local arena=zones and zones:FindFirstChild(config.QUEST.arena)
   local at=arena and position(arena)
   if at then move(at,12)else stopMove()end
   return 'Waiting for Tony Uch in the arena'
  end
 end
 tony.step=stepTony;tony.plan=plan;tony.snapshot=snapshot
end
-- ESP: el estado PvP procede del atributo del jugador, no de la apariencia.
local espGui=Instance.new('ScreenGui');espGui.Name='ZoKShinobiESP';espGui.ResetOnSpawn=false;espGui.IgnoreGuiInset=true;espGui.Parent=player:WaitForChild('PlayerGui')
local espRecords={}
local function pvpStatus(value)
 if value==true then return 'PvP ON',Color3.fromRGB(244,110,137)end
 if value==false then return 'PvP OFF',Color3.fromRGB(110,214,177)end
 return 'PvP ?',Color3.fromRGB(180,180,195)
end
local function clearESP(other)
 local record=espRecords[other]
 if record then record.label:Destroy();record.highlight:Destroy();espRecords[other]=nil end
end
local function updateESP()
 local _,_,selfRoot=character();local seen={}
 for _,other in ipairs(Players:GetPlayers())do if other~=player then
  local model=other.Character;local root=model and model:FindFirstChild('HumanoidRootPart');local head=model and(model:FindFirstChild('Head')or root);local health=model and model:FindFirstChildOfClass('Humanoid')
  if cfg.gameplayMode=='Illegal'and cfg.playerEsp and root and head and health and health.Health>0 then
   seen[other]=true
   local record=espRecords[other]
   if record and record.character~=model then clearESP(other);record=nil end
   if not record then
    local billboard=Instance.new('BillboardGui');billboard.Name='PlayerESP';billboard.Adornee=head;billboard.Size=UDim2.fromOffset(230,67);billboard.StudsOffsetWorldSpace=Vector3.new(0,3,0);billboard.AlwaysOnTop=true;billboard.Parent=espGui
    local text=Instance.new('TextLabel');text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1;text.Font=Enum.Font.GothamBold;text.TextSize=12;text.TextStrokeColor3=Color3.fromRGB(10,10,15);text.TextStrokeTransparency=.25;text.Parent=billboard
    local highlight=Instance.new('Highlight');highlight.Name='PlayerOutline';highlight.Adornee=model;highlight.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop;highlight.FillTransparency=.9;highlight.OutlineTransparency=.2;highlight.Parent=espGui
    record={character=model,label=billboard,text=text,highlight=highlight};espRecords[other]=record
   end
   local status,color=pvpStatus(other:GetAttribute('pvp'))
   local level=other:GetAttribute('level');local distance=selfRoot and math.floor((root.Position-selfRoot.Position).Magnitude)or 0
   local protection=model:FindFirstChildOfClass('ForceField')and' · Protected'or''
   record.text.Text=other.DisplayName..'  @'..other.Name..'\nLv '..tostring(level or'?')..' · HP '..math.ceil(health.Health)..'/'..math.ceil(health.MaxHealth)..' · '..distance..' studs\n'..status..protection
   record.text.TextColor3=color;record.highlight.FillColor=color;record.highlight.OutlineColor=color
  end
 end end
 local remove={};for other in pairs(espRecords)do if not seen[other]then table.insert(remove,other)end end
 for _,other in ipairs(remove)do clearESP(other)end
end
local espAt=0
table.insert(connections,RunService.Heartbeat:Connect(function()
 if os.clock()-espAt<.2 then return end;espAt=os.clock();updateESP()
end))
-- Reparto de puntos entre las estadisticas seleccionadas, respetando el limite nativo.
local autoStats={pending=nil,last=0,message='OFF',confirmed=0}
local function statAllocation(profile,selection)
 local payload=progression.new_stats();local available=math.max(0,math.floor(profile.stat_points or 0));local total=0
 while available>0 do
  local open={}
  for _,stat in ipairs(progression.STATS)do
   if selection[stat.id]and(profile.stats[stat.id]or 0)+payload[stat.id]<progression.MAX_STAT then open[#open+1]=stat.id end
  end
  if #open==0 then break end
  local amount=math.max(1,math.floor(available/#open))
  for _,id in ipairs(open)do
   local take=math.min(available,amount,progression.MAX_STAT-(profile.stats[id]or 0)-payload[id])
   payload[id]+=take;available-=take;total+=take
  end
 end
 return payload,total
end
local function updateAutoStats()
 if not alive then return end
 local profile=state.profile();if not profile then autoStats.message='Waiting for profile';return end
 local pending=autoStats.pending
 if pending then
  local done=true
  for id,target in pairs(pending.expected)do if(profile.stats[id]or 0)<target then done=false;break end end
  if done then autoStats.confirmed+=pending.total;autoStats.pending=nil;autoStats.message='Assigned '..pending.total..' points'
  elseif os.clock()-pending.at>5 then autoStats.pending=nil;autoStats.last=os.clock()+5;autoStats.message='Server did not confirm; waiting'
  else autoStats.message='Waiting for server';return end
 end
 if not cfg.autoStats then autoStats.message='OFF';return end
 if state.screen()~='game'or os.clock()-autoStats.last<.5 then return end
 if next(cfg.statsSelection)==nil then autoStats.message='Select stats first';return end
 local payload,total=statAllocation(profile,cfg.statsSelection)
 if total==0 then autoStats.message=(profile.stat_points or 0)>0 and'Selected stats are capped'or'Waiting for points';return end
 local expected={};for id,amount in pairs(payload)do if amount>0 then expected[id]=(profile.stats[id]or 0)+amount end end
 autoStats.last=os.clock();autoStats.pending={expected=expected,total=total,at=os.clock()}
 local ok,err=pcall(network.stats_add.Fire,payload)
 if not ok then autoStats.pending=nil;autoStats.message='Allocation error: '..tostring(err);autoStats.last=os.clock()+5 end
end
local statsAt=0
table.insert(connections,RunService.Heartbeat:Connect(function()
 if os.clock()-statsAt<.25 then return end;statsAt=os.clock()
 local ok,err=pcall(updateAutoStats);if not ok then autoStats.message='Error: '..tostring(err)end
end))
-- Menu.
local gui=Instance.new('ScreenGui');gui.Name='ZoKShinobi';gui.ResetOnSpawn=false;gui.Parent=player:WaitForChild('PlayerGui')
local function build(class,parent,properties)
 local object=Instance.new(class);for key,value in pairs(properties)do object[key]=value end;if class=='ScrollingFrame'then object.ClipsDescendants=true end;object.Parent=parent
 if object:IsA('GuiObject')then object.AutoLocalize=false end
 if class=='TextButton'then
  object.AutoButtonColor=false;object.BackgroundTransparency=.12
  local edge=Instance.new('UIStroke');edge.Color=Color3.fromRGB(174,141,220);edge.Transparency=.82;edge.Thickness=1;edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;edge.Parent=object
  local function hover(enter)
   if not alive then return end
   TweenService:Create(object,TweenInfo.new(.16),{BackgroundTransparency=enter and 0 or .12}):Play()
   TweenService:Create(edge,TweenInfo.new(.16),{Transparency=enter and .28 or .82}):Play()
  end
  -- Roblox elimina estas conexiones junto con el boton al reconstruir una lista.
  object.MouseEnter:Connect(function()hover(true)end)
  object.MouseLeave:Connect(function()hover(false)end)
 end
 return object
end
local panel=build('Frame',gui,{Size=UDim2.fromOffset(630,464),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundTransparency=.07,BackgroundColor3=Color3.fromRGB(15,14,20),BorderSizePixel=0,Active=true})
build('UICorner',panel,{CornerRadius=UDim.new(0,10)})
local outline=build('UIStroke',panel,{Color=Color3.fromRGB(155,105,220),Transparency=.2,Thickness=1.2})
local scale=build('UIScale',panel,{Scale=.86})
local camera=workspace.CurrentCamera
local function resize()
 if not camera then return end
 scale.Scale=math.min(.86,(camera.ViewportSize.X-28)/630,(camera.ViewportSize.Y-28)/464)
end
resize()
if camera then table.insert(connections,camera:GetPropertyChangedSignal('ViewportSize'):Connect(resize))end
build('UIGradient',panel,{Rotation=115,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(255,255,255)),ColorSequenceKeypoint.new(.55,Color3.fromRGB(225,215,245)),ColorSequenceKeypoint.new(1,Color3.fromRGB(170,145,215))})})
build('Frame',panel,{Position=UDim2.fromOffset(14,48),Size=UDim2.new(1,-28,0,1),BackgroundColor3=Color3.fromRGB(80,68,102),BorderSizePixel=0})
local title=build('TextLabel',panel,{Text='ZoK   /   Shinobi Origins',Size=UDim2.fromOffset(320,40),Position=UDim2.fromOffset(18,5),BackgroundTransparency=1,TextColor3=Color3.fromRGB(208,184,244),Font=Enum.Font.GothamBold,TextSize=18,TextXAlignment=Enum.TextXAlignment.Left})
local rankLabel=build('TextLabel',panel,{Text='Mission rank',Size=UDim2.fromOffset(200,25),Position=UDim2.fromOffset(18,51),BackgroundTransparency=1,TextColor3=Color3.fromRGB(200,200,210),Font=Enum.Font.Gotham,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left})
local buttons={}
local toggle
local chakraButton
local bossToggle
local bossButtons={}
local slotButtons={}
local keyButton
local airButton
local pvpToggle,pvpHint
local skillsToggle,skillsHint,manualAimToggle
local espToggle
local statsToggle,statsHint,statsPoints
local statsButtons={}
local skillButtons={}
local refreshPvP
local pvpListConnections={}
local autoLevelButton
local autoRankButton
local capturingKey=false
local distanceLabel,sliderFill,sliderKnob
local statusLabel=build('TextLabel',panel,{Text='Ready',Position=UDim2.fromOffset(18,416),Size=UDim2.new(1,-36,0,43),BackgroundTransparency=1,TextColor3=Color3.fromRGB(175,175,188),TextSize=12,Font=Enum.Font.Gotham,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left})
local function refreshBossButtons(force)
 updateBossTimers(force)
 for id,button in pairs(bossButtons)do
  local timer=bossTimers.states[id]or{label='No spawn data'}
  button.Text=(cfg.bossSelection[id]and'[x] 'or'[ ] ')..button:GetAttribute('BossName')..'\n'..timer.label
  button.TextColor3=timer.ready and Color3.fromRGB(123,229,184)or Color3.fromRGB(211,205,224)
  button.BackgroundColor3=cfg.bossSelection[id]and Color3.fromRGB(103,61,153)or Color3.fromRGB(34,32,43)
 end
end
do
 function travelModes.available()
  local selected=modes.get(state.equipped_bloodline());local c={0}
  if selected then
   if selected.tomoe then for level=1,math.min(selected.tomoe,state.tomoe_cap())do if not state.tomoe_locked(level)then c[#c+1]=level end end;if state.mode_awakened()then c[#c+1]=selected.tomoe+1 end
   elseif state.mode_awakened()then c[#c+1]=1 end
  end
  local _,_,_,family=maximumForms();local z={0};local unlocked=player:GetAttribute(family and family.unlocked or beast.UNLOCKED)or 0
  for level in pairs(family and family.forms or beast.FORMS)do if type(level)=='number'and level<=unlocked then z[#z+1]=level end end
  table.sort(z);return c,z
 end
 function travelModes.paint()
  if not travelModes.container then return end
  local c,z=travelModes.available()
  local offset=travelModes.offset or 0
  local zTop=math.max(391,327+math.ceil(#c/5)*38+8)
  travelModes.buttons.Z.Position=UDim2.fromOffset(18,zTop-offset)
  local signature=table.concat(c,',')..'/'..table.concat(z,',')
  if signature~=travelModes.signature then
   travelModes.signature=signature
   for _,list in pairs(travelModes.levels)do for _,record in ipairs(list)do record.connection:Disconnect();record.button:Destroy()end end
   travelModes.levels={C={},Z={}}
   for _,section in ipairs({{key='C',list=c,y=327-offset},{key='Z',list=z,y=zTop+46-offset}})do
    for i,level in ipairs(section.list)do
     local button=build('TextButton',travelModes.container,{Text=level==0 and'Max'or tostring(level),Position=UDim2.fromOffset(18+((i-1)%5)*92,section.y+math.floor((i-1)/5)*38),Size=UDim2.fromOffset(85,32),BackgroundColor3=Color3.fromRGB(34,32,43),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0})
     build('UICorner',button,{CornerRadius=UDim.new(0,6)})
     local key=section.key;local connection=button.Activated:Connect(function()api.setFarmForm(key,nil,level)end)
     table.insert(travelModes.levels[key],{button=button,connection=connection,level=level})
    end
   end
  end
  if manualAimToggle then manualAimToggle.Position=UDim2.fromOffset(18,zTop+46+math.ceil(#z/5)*38+10-offset)end
  for key,button in pairs(travelModes.buttons)do button.Text=key..' Mode: '..(cfg['mode'..key..'Enabled']and'ON'or'OFF')end
  for key,list in pairs(travelModes.levels)do for _,record in ipairs(list)do record.button.BackgroundColor3=cfg['mode'..key..'Level']==record.level and Color3.fromRGB(103,61,153)or Color3.fromRGB(34,32,43)end end
 end
end
-- El orden, los requisitos y los desbloqueos proceden de la lista y estado originales.
function api.titleTracker.requirement(definition)
 local identity=getthreadidentity();setthreadidentity(2)
 local ok,text=pcall(api.titleTracker.config.need_text,definition)
 setthreadidentity(identity);assert(ok,text);return text
end
function api.titleTracker.snapshot()
 local data=state.titles();local rows={};local unlocked=0
 for _,category in ipairs(api.titleTracker.config.CATEGORIES)do
  for _,definition in ipairs(api.titleTracker.config.LIST)do if definition.category==category.id then
   local owned=data.owned and data.owned[definition.id]==true
   local current
   if definition.need=='hours'then current=type(data.play_seconds)=='number'and data.play_seconds/3600 or nil
   elseif table.find({'missions','s_rank','bosses','beasts'},definition.need)then current=data[definition.need]end
   local soon=api.titleTracker.config.soon(definition)
   if soon then current=nil end
   if owned then unlocked+=1 end
   rows[#rows+1]={id=definition.id,name=definition.name,category=category.id,requirement=api.titleTracker.requirement(definition),unlocked=owned,current=current,goal=definition.count,soon=soon,equipped=table.find(data.slots or{},definition.id)~=nil,shown=data.shown==definition.id}
  end end
 end
 return {unlocked=unlocked,total=#rows,rows=rows}
end
function api.getTitlesProgress()return api.titleTracker.snapshot()end
local function paint(periodic)
 if periodic and (not gui.Enabled or os.clock()<(api.nextPaint or 0))then return end
 api.nextPaint=os.clock()+.2
 travelModes.paint()
 for name,button in pairs(route.ground.modeButtons)do button.BackgroundColor3=cfg.gameplayMode==name and Color3.fromRGB(103,61,153)or Color3.fromRGB(34,32,43)end
 for rank,button in pairs(buttons)do button.BackgroundColor3=not cfg.autoLevel and rank==cfg.rank and Color3.fromRGB(103,61,153)or Color3.fromRGB(34,32,43)end
 toggle.Text=running and mode=='quest'and'Auto Quest: ON'or'Auto Quest: OFF';statusLabel.Text=running and mode=='boss'and bossTimers.readout and (bossTimers.readout..'   |   '..message)or message
 if chakraButton then chakraButton.Text=cfg.autoChakra and'Auto Chakra: ON'or'Auto Chakra: OFF'end
 if tony.button then tony.button.Text=running and mode=='tony'and'Auto Susanoo: ON'or'Auto Susanoo: OFF'end
 if bossToggle then bossToggle.Text=('Auto Boss: %s   |   0 HP: %d'):format(running and mode=='boss'and'ON'or'OFF',bossTimers.observed or 0)end
 if bossTimers.missions.toggle then bossTimers.missions.toggle.Text=cfg.bossAutoQuest and'Auto Quest: ON'or'Auto Quest: OFF';bossTimers.missions.toggle.BackgroundColor3=cfg.bossAutoQuest and Color3.fromRGB(103,61,153)or Color3.fromRGB(34,32,43)end
 if statsToggle then statsToggle.Text=cfg.autoStats and'Auto Stats: ON'or'Auto Stats: OFF'end
 if statsHint then statsHint.Text=autoStats.message end
 if statsPoints then
  local profile=state.profile()
  statsPoints.Text='Available points: '..tostring(profile and profile.stat_points or 0)..' · Cap: '..progression.MAX_STAT
  for id,button in pairs(statsButtons)do
   button.Text=(cfg.statsSelection[id]and'[x] 'or'[ ] ')..button:GetAttribute('StatName')..'\n'..tostring(profile and profile.stats[id]or 0)..'/'..progression.MAX_STAT
   button.BackgroundColor3=cfg.statsSelection[id]and Color3.fromRGB(103,61,153)or Color3.fromRGB(34,32,43)
  end
 end
 if espToggle then espToggle.Text=cfg.playerEsp and'Player ESP: ON'or'Player ESP: OFF'end
 if manualAimToggle then manualAimToggle.Text=cfg.gameplayMode=='Legit'and'NPC Auto Aim: Illegal only'or(cfg.manualAim and'NPC Auto Aim: ON'or'NPC Auto Aim: OFF')end
 if skillsToggle then skillsToggle.Text=cfg.autoSkills and'Auto Skills: ON'or'Auto Skills: OFF'end
 if skillsHint then skillsHint.Text=skillCycle.message end
 for key,button in pairs(skillButtons)do button.BackgroundColor3=cfg.skills[key]and Color3.fromRGB(103,61,153)or Color3.fromRGB(34,32,43)end
 if pvpToggle then pvpToggle.Text=pvp.enabled and'Silent Aim: ON'or'Silent Aim: OFF'end
 if pvpHint then pvpHint.Text=pvp.message end
 if airButton then airButton.Text=cfg.gameplayMode=='Legit'and'Air Skills: Illegal only'or(cfg.airSkills and'Air Skills: ON'or'Air Skills: OFF')end
 if autoRankButton then autoRankButton.Text=running and mode=='rank'and'Auto Rank: ON'or'Auto Rank: OFF'end
 if autoLevelButton then autoLevelButton.Text=cfg.autoLevel and'Auto Level: ON'or'Auto Level: OFF'end
 if keyButton then keyButton.Text=capturingKey and'Press a key · Esc to cancel'or('Hide / Show: '..cfg.hideKey)end
 if distanceLabel then
  distanceLabel.Text=cfg.gameplayMode=='Legit'and('Combat distance: '..cfg.legitDistance..' studs')or('Distance above target: '..cfg.distance..' studs')
  local fraction=cfg.gameplayMode=='Legit'and(cfg.legitDistance-3)/3 or(cfg.distance-3)/22
  sliderFill.Size=UDim2.new(fraction,0,1,0);sliderKnob.Position=UDim2.new(fraction,-7,.5,-7)
 end
 for slot,button in pairs(slotButtons)do button.BackgroundColor3=cfg.weaponSlot==slot and Color3.fromRGB(103,61,153)or Color3.fromRGB(34,32,43)end
 refreshBossButtons()
end
function api.setAutoStats(value)cfg.autoStats=value==true;autoStats.message=cfg.autoStats and'Ready'or'OFF';save();paint()end
function api.setStatSelected(id,value)
 local valid=false;for _,stat in ipairs(progression.STATS)do if stat.id==id then valid=true;break end end
 assert(valid,'Unknown stat');cfg.statsSelection[id]=value==true and true or nil;save();paint()
end
function api.getBossMissionState()local m=bossTimers.missions;return {enabled=cfg.bossAutoQuest,boss=m.boss,quest=m.quest,message=m.message,accepted=m.accepted,pending=m.pending and m.pending.stage,blocked=table.clone(m.blocked)}end
function api.getRaidPlans()local plans={};for id in pairs(raidDefinitions)do plans[id]=raidPreparation(id)end;return plans end
function api.getAutoStatsState()return {enabled=cfg.autoStats,selected=table.clone(cfg.statsSelection),message=autoStats.message,confirmed=autoStats.confirmed,pending=autoStats.pending~=nil}end
function api.setPlayerESP(value)cfg.playerEsp=value==true;save();updateESP();paint()end
function api.getESPState()
 local players={};local count=0
 for _,other in ipairs(Players:GetPlayers())do if other~=player then
  local status=pvpStatus(other:GetAttribute('pvp'));table.insert(players,{userId=other.UserId,name=other.Name,status=status,loaded=espRecords[other]~=nil})
  if espRecords[other]then count+=1 end
 end end
 return {enabled=cfg.playerEsp,markers=count,players=players}
end
function api.setManualAim(value)cfg.manualAim=value==true;if not cfg.manualAim then manualAim.target=nil;manualAim.faceUntil=0 end;save();paint()end
function api.getManualAimState()return {enabled=cfg.manualAim,target=manualAim.target and manualAim.target.Name,redirects=manualAim.redirects,bossRange=100}end
function api.setWebhookUrl(value)
 value=tostring(value or''):match('^%s*(.-)%s*$')
 if value~=''and not dropWebhook.validUrl(value)then dropWebhook.message='Invalid Discord webhook URL';return false end
 cfg.webhookUrl=value;dropWebhook.reset();dropWebhook.message=value==''and'No webhook configured'or'Webhook saved';save();return true
end
function api.setWebhookEnabled(value)
 if value and not dropWebhook.validUrl(cfg.webhookUrl)then dropWebhook.message='Add a Discord webhook first';return false end
 cfg.webhookEnabled=value==true;dropWebhook.reset();dropWebhook.message=cfg.webhookEnabled and'Watching Legendary+ drops'or'OFF';save();return true
end
function api.testWebhook(grade)
 if not dropWebhook.validUrl(cfg.webhookUrl)then dropWebhook.message='Add a Discord webhook first';return false end
 grade=grade=='mythic'and'Mythic'or'Legendary'
 dropWebhook.queue['__simulation_'..grade]={name=grade=='Mythic'and(items.get('outfit_obuto').name)or(items.get('acc_hidano_necklace').name),rarity=grade,count=1,total=1,simulation=true}
 dropWebhook.testing=true;dropWebhook.message='Simulation queued';return true
end
function api.getWebhookState()return {enabled=cfg.webhookEnabled,configured=dropWebhook.validUrl(cfg.webhookUrl),message=dropWebhook.message,sent=dropWebhook.sent}end
function api.selectEquipmentSlot(slot)
 assert(slot==1 or slot==2 or slot==3,'Choose slot 1, 2 or 3');cfg.equipmentSlot=slot;save()
 if skillCycle.equipment.renderPreview then skillCycle.equipment.renderPreview()end
 if skillCycle.equipment.buttons then for n,b in ipairs(skillCycle.equipment.buttons)do b.BackgroundColor3=n==slot and Color3.fromRGB(103,61,153)or Color3.fromRGB(34,32,43)end end
end
function api.saveEquipmentPreset(slot)
 slot=slot or cfg.equipmentSlot;assert(slot==1 or slot==2 or slot==3,'Choose slot 1, 2 or 3')
 local eq=skillCycle.equipment
 if running or eq.target or eq.rotation or cfg.farmEquipment then eq.message='Pause farm and wait for restoration before saving';return false end
 local snap=eq.capture();if not snap then eq.message='Waiting for equipment';return false end
 cfg.equipmentPresets[tostring(slot)]=snap;eq.message='Saved Slot '..slot;save();if eq.renderPreview then eq.renderPreview()end;return true
end
function api.loadEquipmentPreset(slot)
 slot=slot or cfg.equipmentSlot;assert(slot==1 or slot==2 or slot==3,'Choose slot 1, 2 or 3')
 local eq=skillCycle.equipment;local snap=cfg.equipmentPresets[tostring(slot)]
 if not snap then eq.message='Slot '..slot..' is empty';return false end
 local valid,why=eq.validate(snap);if not valid then eq.message=why;return false end
 running=false;cfg.autoSusanoo=false;perfect.release();tony.release();releaseModeCharge();stopMove()
 if not eq.begin(snap,'Loaded Slot '..slot,false)then return false end
 cfg.farmEquipment=nil;save();paint();return true
end
function api.getEquipmentPresetPreview(slot)
 slot=slot or cfg.equipmentSlot;assert(slot==1 or slot==2 or slot==3,'Choose slot 1, 2 or 3')
 local bar,clothes=skillCycle.equipment.preview(cfg.equipmentPresets[tostring(slot)])
 return {skills=bar,clothes=clothes,empty=cfg.equipmentPresets[tostring(slot)]==nil}
end
function api.getEquipmentPresetState()
 local filled={};for n=1,3 do filled[n]=cfg.equipmentPresets[tostring(n)]~=nil end
 return {selected=cfg.equipmentSlot,filled=filled,message=skillCycle.equipment.message,applying=skillCycle.equipment.target~=nil,backup=cfg.farmEquipment~=nil}
end
function api.setAutoSkills(value)cfg.autoSkills=value==true;skillCycle.message=cfg.autoSkills and'Ready'or'OFF';save();paint()end
function api.setSkillSelected(key,value)skillCycle.checkAfter=0;assert(table.find(skillKeys,key),'Unknown skill key');cfg.skills[key]=value==true;skillCycle.pending=nil;save();paint()end
function api.getAutoSkillsState()return {enabled=cfg.autoSkills,selected=table.clone(cfg.skills),message=skillCycle.message,pending=skillCycle.pending and skillCycle.pending.skill.id,attempts=skillCycle.casts,available=skillCycle.count,attemptHistory=table.clone(skillCycle.history),holding=skillCycle.hold.valid()and skillCycle.hold.id or nil}end
function api.setPvPTarget(userId)
 assert(type(userId)=='number'and userId>0 and userId==math.floor(userId),'Invalid UserId')
 assert(userId~=player.UserId,'Choose another player')
 cfg.pvpTarget=userId;save();pvp.message='Target selected';if refreshPvP then refreshPvP()end;paint()
end
function api.setPvPEnabled(value)
 pvp.enabled=value==true
 if cfg.gameplayMode=='Legit'then pvp.enabled=false;pvp.message='Silent Aim requires Illegal mode';paint();return end
 if pvp.enabled then running=false;cfg.autoSusanoo=false;perfect.release();tony.release();save();rankRequest=nil;stopMove();releaseModeCharge();pvp.message='Select a player'
 else pvp.message='OFF'end
 paint()
end
function api.getPvPState()return {enabled=pvp.enabled,target=cfg.pvpTarget,message=pvp.message,redirects=pvp.redirects}end
function api.setAirSkills(value)cfg.airSkills=value==true;save();paint()end
function api.setHideKey(name)assert(validHideKey(name),'Choose a keyboard key');cfg.hideKey=name;capturingKey=false;save();paint()end
function api.setDistance(value)
 assert(type(value)=='number'and value==value,'Invalid distance')
 if cfg.gameplayMode=='Legit'then cfg.legitDistance=math.clamp(math.floor(value*10+.5)/10,3,6)else cfg.distance=math.clamp(math.floor(value+.5),3,25)end;save();paint()
end
function api.setWeaponSlot(slot)assert(slot==1 or slot==2,'Choose slot 1 or 2');cfg.weaponSlot=slot;save();paint()end
function api.setRank(rank)
 assert(table.find(ranks,rank),'Unknown mission rank')
 cfg.rank=rank;cfg.autoLevel=false;chosen=nil;stopMove();save();paint()
end
function api.setEnabled(value)
 running=value==true;if running then cfg.autoSusanoo=false;perfect.release();tony.release();save();mode='quest';pvp.enabled=false;pvp.message='OFF'end;bossTarget=nil;chosen=nil;requestAt=-math.huge;stopMove();message=running and'Searching for '..cfg.rank..'-rank missions'or'Paused';paint()
end
function api.setAutoLevel(value)
 cfg.autoLevel=value==true;chosen=nil;stopMove();save()
 if cfg.autoLevel then api.setEnabled(true)elseif mode=='quest'then api.setEnabled(false)end
 paint()
end
function api.getLevelPlan()
 local _,_,root=character();if not root then return end
 local best
 for _,entry in pairs(candidates(true))do local score,xp=levelScore(entry,root.Position)
  if score and(not best or score>best.score)then best={id=entry.quest.id,title=entry.quest.title,rank=entry.quest.rank,level=entry.quest.level,xp=xp,score=score}end
 end
 return best
end
function api.getRankPlan()return rankPlan(state.rank(),state.profile(),mode=='rank'and rankGoal or nil)end
function api.setAutoRank(value)
 if value then
  local nextRank=ninjaRank.next(state.rank().rank)
  if not nextRank then message='Maximum rank reached';paint();return end
  running=true;cfg.autoSusanoo=false;perfect.release();tony.release();save();pvp.enabled=false;pvp.message='OFF';mode='rank';rankGoal=ninjaRank.RANKS[#ninjaRank.RANKS].id;rankRequest=nil;chosen=nil;bossTarget=nil;rankActionAt=-math.huge;stopMove();message='Checking rank requirements'
 elseif mode=='rank'then running=false;rankRequest=nil;stopMove();message='Paused'end
 paint()
end
function api.setBossSelected(id,value)
 local found=false;for _,boss in ipairs(bossCatalog)do if boss.id==id then found=true;break end end
 assert(found,'Unknown boss')
 cfg.bossSelection[id]=value==true and true or nil
 if not value and bossTimers.focus then bossTimers.clearWatch()end
 if bossTimers.filter then bossTimers.filter()end
 if bossTarget and not validBoss(bossTarget)then bossTarget=nil;if mode=='boss'then stopMove()end end
 save();paint()
end
function api.setBossAutoQuest(value)
 cfg.bossAutoQuest=value==true
 local m=bossTimers.missions;m.pending=nil;m.blocked={};m.rewardSince=nil;m.confirmed=nil
 m.message=cfg.bossAutoQuest and'Boss missions enabled'or'Boss missions disabled'
 if running and mode=='boss'then bossTarget=nil;stopMove();message='Searching for selected bosses'end
 save();paint()
end
function api.setBossEnabled(value)
 bossTimers.clearWatch();bossTimers.readout=nil
 if value then running=true;cfg.autoSusanoo=false;perfect.release();tony.release();save();pvp.enabled=false;pvp.message='OFF';mode='boss';chosen=nil;bossTarget=nil;stopMove();message='Searching for selected bosses'
 elseif mode=='boss'then running=false;bossTarget=nil;stopMove();message='Paused'end
 paint()
end
function api.getBosses()
 updateBossTimers(false)
 local list={};for _,boss in ipairs(bossCatalog)do table.insert(list,{id=boss.id,name=boss.name,level=boss.level,selected=cfg.bossSelection[boss.id]==true,category=boss.category,spawn=table.clone(bossTimers.states[boss.id])})end
 return list
end
function api.setAutoSusanoo(value)
 cfg.autoSusanoo=value==true
 if cfg.autoSusanoo then running=true;mode='tony';pvp.enabled=false;tony.completed=false;tony.lastAction=-math.huge;chosen=nil;bossTarget=nil;stopMove();message='Checking Tony Uch requirements'
 elseif mode=='tony'then running=false;perfect.release();tony.release();stopMove();releaseModeCharge();message='Paused'end
 save();paint()
end
function api.getAutoSusanooState()local info=tony.snapshot();info.enabled=running and mode=='tony';info.completed=tony.completed;info.plan=tony.plan(info);return info end
api.getAutoMGState=api.getAutoPerfectState
function api.setFarmForm(key,enabled,level)
 assert(key=='C'or key=='Z','Choose C or Z')
 if enabled~=nil then cfg['mode'..key..'Enabled']=enabled==true end
 if level~=nil then assert(type(level)=='number'and level>=0 and level<=10,'Invalid mode level');cfg['mode'..key..'Level']=math.floor(level)end
 releaseModeCharge();travelModes.last=0;save();paint()
end
function api.getFarmForms()local c,z=travelModes.available();return {C={enabled=cfg.modeCEnabled,level=cfg.modeCLevel,available=c},Z={enabled=cfg.modeZEnabled,level=cfg.modeZLevel,available=z}}end
function api.setGameplayMode(value)
 assert(value=='Illegal'or value=='Legit','Invalid gameplay mode')
 if cfg.gameplayMode~=value then bossTimers.clearWatch();stopMove();releaseModeCharge();manualAim.target=nil;pvp.enabled=false;cfg.gameplayMode=value;chosen=nil;bossTarget=nil end
 skillCycle.pending=nil;skillCycle.checkAfter=0
 save();paint()
end
function api.getNavigationState()local _,h=character();return {revision=api.revision,manualControl=route.ground.manual(),cameraControlled=false,inputMethod='native movement vector',segmented=route.ground.localRouting==true,gameplayMode=cfg.gameplayMode,status=route.ground.status,phase=route.ground.phase,aimAttemptAccuracy=.9,keys=table.clone(route.ground.keys or{}),index=route.ground.index,waypoints=route.ground.points and #route.ground.points or 0,hasFlightForce=route.velocity~=nil,holdingForward=route.ground.forward==true,walkSpeed=h and h.WalkSpeed,computing=route.ground.computing}end
function api.getAutoChakraState()return {enabled=cfg.autoChakra,current=state.player.chakra(),maximum=state.player.chakra_max(),status=chakraStatus,restarts=autoCharge.restarts}end
function api.setAutoChakra(value)cfg.autoChakra=value==true;if not cfg.autoChakra then releaseAutoCharge();autoCharge.lastValue=nil;autoCharge.retryAfter=0 end;chakraStatus=cfg.autoChakra and'Ready'or'OFF';save();paint()end
function api.getState()return {revision=api.revision,gameplayMode=cfg.gameplayMode,combatDistance=cfg.legitDistance,navigation=route.ground.status,autoSusanoo=running and mode=='tony',antiAfk=alive and antiAfk.enabled,airSkills=cfg.airSkills,travelModes=travelModes.message,modeBar=state.mode(),autoRank=running and mode=='rank',rankGoal=rankGoal,autoLevel=cfg.autoLevel,hideKey=cfg.hideKey,mode=mode,bossEnabled=running and mode=='boss',bossAutoQuest=cfg.bossAutoQuest,bossSelection=table.clone(cfg.bossSelection),bossTarget=bossTarget and bossTarget.Name,autoChakra=cfg.autoChakra,chakraStatus=chakraStatus,chakra=state.player.chakra(),chakraMax=state.player.chakra_max(),rank=cfg.rank,enabled=running,message=message,quest=state.quest(),destination=route.goal and tostring(route.goal),travelSpeed=cfg.gameplayMode=='Legit'and(route.ground.speed or 0)or route.speed,corrections=route.corrections,hoverHeight=cfg.distance,weaponSlot=cfg.weaponSlot,following=route.follow~=nil}end
function api.getBossResults()
 return {observed=bossTimers.observed or 0,last=bossTimers.lastResult and table.clone(bossTimers.lastResult)}
end
function api.destroy()
 bossTimers.clearWatch()
 if api.closeBossMap then api.closeBossMap(false)end
 skillCycle.hold.destroy();skillCycle.equipment.flush();alive=false;running=false;route.ground.destroy();for _,list in pairs(travelModes.levels)do for _,record in ipairs(list)do record.connection:Disconnect()end end;tony.release();perfect.release();pcall(releaseAutoCharge);manualAim.target=nil;if combat.attack==manualAim.attack then combat.attack=manualAim.originalAttack end;pvp.enabled=false;if aim.point==silentAimPoint then aim.point=originalAimPoint end;for _,connection in ipairs(pvpListConnections)do connection:Disconnect()end;if state.skill_gate==airSkillGate then state.skill_gate=originalSkillGate end;releaseModeCharge();stopMove();for _,connection in ipairs(connections)do connection:Disconnect()end
 for _,tween in ipairs(visualTweens)do tween:Cancel()end
 espGui:Destroy();table.clear(espRecords);gui:Destroy();if env.ZoKShinobi==api then env.ZoKShinobi=nil end
end
for i,rank in ipairs(ranks)do
 local button=build('TextButton',panel,{Text=rank,Position=UDim2.fromOffset(18+(i-1)*65,83),Size=UDim2.fromOffset(58,36),BackgroundColor3=Color3.fromRGB(34,32,43),TextColor3=Color3.fromRGB(230,230,238),TextSize=15,Font=Enum.Font.GothamBold,BorderSizePixel=0})
 build('UICorner',button,{CornerRadius=UDim.new(0,6)});buttons[rank]=button
 table.insert(connections,button.Activated:Connect(function()api.setRank(rank)end))
end
toggle=build('TextButton',panel,{Text='',Position=UDim2.fromOffset(18,137),Size=UDim2.new(1,-36,0,38),BackgroundColor3=Color3.fromRGB(103,61,153),TextColor3=Color3.fromRGB(240,235,250),Font=Enum.Font.GothamBold,TextSize=14,BorderSizePixel=0})
build('UICorner',toggle,{CornerRadius=UDim.new(0,6)})
table.insert(connections,toggle.Activated:Connect(function()api.setEnabled(not(running and mode=='quest'))end))
chakraButton=build('TextButton',panel,{Text='',Position=UDim2.fromOffset(18,187),Size=UDim2.new(1,-36,0,38),BackgroundColor3=Color3.fromRGB(49,40,65),TextColor3=Color3.fromRGB(240,235,250),Font=Enum.Font.GothamBold,TextSize=14,BorderSizePixel=0})
build('UICorner',chakraButton,{CornerRadius=UDim.new(0,6)})
table.insert(connections,chakraButton.Activated:Connect(function()api.setAutoChakra(not cfg.autoChakra)end))
local bossLabel=build('TextLabel',panel,{Text='Bosses · Multiple selection',Size=UDim2.new(1,-36,0,25),Position=UDim2.fromOffset(18,237),BackgroundTransparency=1,TextColor3=Color3.fromRGB(200,200,210),Font=Enum.Font.Gotham,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left})
for i,boss in ipairs(bossCatalog)do
 local button=build('TextButton',panel,{Text='',Position=UDim2.fromOffset(18+((i-1)%2)*231,272+math.floor((i-1)/2)*55),Size=UDim2.fromOffset(223,47),BackgroundColor3=Color3.fromRGB(34,32,43),TextColor3=Color3.fromRGB(230,230,238),Font=Enum.Font.Gotham,TextSize=13,BorderSizePixel=0})
 button:SetAttribute('BossName',boss.name..' · Lv '..tostring(boss.level or'?')..(boss.category=='raid'and' · Raid'or''));button.LayoutOrder=i;bossButtons[boss.id]=button
 build('UICorner',button,{CornerRadius=UDim.new(0,6)})
 table.insert(connections,button.Activated:Connect(function()api.setBossSelected(boss.id,not cfg.bossSelection[boss.id])end))
end
bossToggle=build('TextButton',panel,{Text='',Position=UDim2.fromOffset(18,420),Size=UDim2.new(1,-36,0,38),BackgroundColor3=Color3.fromRGB(103,61,153),TextColor3=Color3.fromRGB(240,235,250),Font=Enum.Font.GothamBold,TextSize=14,BorderSizePixel=0})
build('UICorner',bossToggle,{CornerRadius=UDim.new(0,6)})
table.insert(connections,bossToggle.Activated:Connect(function()api.setBossEnabled(not(running and mode=='boss'))end))
-- Pestanas del menu; la configuracion se comparte entre Quest y Boss.
local pages={};local tabs={}
for _,name in ipairs({'Farm','Farm Options','PvP','Stats','Titles','Guides','Others','Farm Settings'})do
 pages[name]=build((name=='Farm Options'or name=='Farm Settings'or name=='PvP'or name=='Titles'or name=='Guides')and'ScrollingFrame'or'Frame',panel,{Name=name,BackgroundTransparency=1,BorderSizePixel=0,Position=UDim2.fromOffset(0,40),Size=UDim2.new(1,0,0,350),Visible=name=='Farm'})
 if name=='Farm Options'or name=='Farm Settings'or name=='PvP'or name=='Titles'or name=='Guides'then pages[name].CanvasSize=UDim2.new();pages[name].AutomaticCanvasSize=Enum.AutomaticSize.Y;pages[name].ScrollBarThickness=3;pages[name].ScrollingDirection=Enum.ScrollingDirection.Y end
end
pages.Quest=build('Frame',pages.Farm,{Name='Quest',BackgroundTransparency=1,Position=UDim2.fromOffset(0,40),Size=UDim2.new(1,0,1,-40),Visible=true})
pages.Boss=build('Frame',pages.Farm,{Name='Boss',BackgroundTransparency=1,Position=UDim2.fromOffset(0,40),Size=UDim2.new(1,0,1,-40),Visible=false})
route.ground.farmTabs={}
for i,name in ipairs({'Quest','Boss'})do
 local button=build('TextButton',pages.Farm,{Text=name,Position=UDim2.fromOffset(18+(i-1)*231,46),Size=UDim2.fromOffset(223,30),BackgroundColor3=name=='Quest'and Color3.fromRGB(103,61,153)or Color3.fromRGB(34,32,43),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0})
 build('UICorner',button,{CornerRadius=UDim.new(0,6)});route.ground.farmTabs[name]=button
 table.insert(connections,button.Activated:Connect(function()for _,key in ipairs({'Quest','Boss'})do pages[key].Visible=key==name;route.ground.farmTabs[key].BackgroundColor3=key==name and Color3.fromRGB(103,61,153)or Color3.fromRGB(34,32,43)end end))
end
rankLabel.Parent=pages.Quest;toggle.Parent=pages.Quest
 autoLevelButton=build('TextButton',pages.Quest,{Text='',Position=UDim2.fromOffset(18,191),Size=UDim2.new(1,-36,0,38),BackgroundColor3=Color3.fromRGB(49,40,65),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=14,BorderSizePixel=0})
 build('UICorner',autoLevelButton,{CornerRadius=UDim.new(0,6)})
 table.insert(connections,autoLevelButton.Activated:Connect(function()api.setAutoLevel(not cfg.autoLevel)end))
 autoRankButton=build('TextButton',pages.Quest,{Text='',Position=UDim2.fromOffset(18,245),Size=UDim2.new(1,-36,0,38),BackgroundColor3=Color3.fromRGB(49,40,65),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=14,BorderSizePixel=0})
 build('UICorner',autoRankButton,{CornerRadius=UDim.new(0,6)})
 table.insert(connections,autoRankButton.Activated:Connect(function()api.setAutoRank(not(running and mode=='rank'))end))
for _,button in pairs(buttons)do button.Parent=pages.Quest end
bossLabel.Size=UDim2.fromOffset(202,25);bossLabel.Parent=pages.Boss;bossLabel.Position=UDim2.fromOffset(18,51)
local bossList=build('ScrollingFrame',pages.Boss,{Name='BossList',Position=UDim2.fromOffset(18,86),Size=UDim2.new(1,-36,0,178),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=3,ScrollBarImageColor3=Color3.fromRGB(154,107,210),ScrollingDirection=Enum.ScrollingDirection.Y})
build('UIGridLayout',bossList,{CellSize=UDim2.new(.5,-6,0,50),CellPadding=UDim2.fromOffset(8,8),FillDirectionMaxCells=2,SortOrder=Enum.SortOrder.LayoutOrder})
for _,button in pairs(bossButtons)do button.Parent=bossList;button.Position=UDim2.new()end
do
 local box=build('TextBox',pages.Boss,{Name='BossSearch',Position=UDim2.fromOffset(222,49),Size=UDim2.fromOffset(250,29),Text='',PlaceholderText='Search bosses',ClearTextOnFocus=false,BackgroundColor3=Color3.fromRGB(38,33,49),TextColor3=Color3.fromRGB(234,227,251),PlaceholderColor3=Color3.fromRGB(185,176,206),Font=Enum.Font.Gotham,TextSize=13,BorderSizePixel=0})
 build('UICorner',box,{CornerRadius=UDim.new(0,6)})
 local aliases={flash_ninja='minato',kuromu='kurama',shukako='shukaku'}
 local function filter()
  local term=box.Text:lower():match('^%s*(.-)%s*$')
  local count,selected=0,0
  for id,b in pairs(bossButtons)do
   local words=b:GetAttribute('BossName'):lower()..' '..id..' '..(aliases[id]or'')
   b.Visible=words:find(term,1,true)~=nil
   if b.Visible then count+=1 end
   if cfg.bossSelection[id]then selected+=1 end
  end
  bossLabel.Text=count==0 and 'No matching bosses' or ('Bosses  %d/%d     %d selected'):format(count,#bossCatalog,selected)
 end
 bossTimers.filter=filter
 table.insert(connections,box:GetPropertyChangedSignal('Text'):Connect(function()bossList.CanvasPosition=Vector2.zero;filter()end))
 filter()
end
bossToggle.Parent=pages.Boss;bossToggle.Position=UDim2.fromOffset(18,282);bossToggle.Size=UDim2.fromOffset(223,38)
do
 local button=build('TextButton',pages.Boss,{Name='BossAutoQuest',Text='',Position=UDim2.fromOffset(249,282),Size=UDim2.fromOffset(223,38),BackgroundColor3=Color3.fromRGB(49,40,65),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0})
 build('UICorner',button,{CornerRadius=UDim.new(0,6)});bossTimers.missions.toggle=button
 table.insert(connections,button.Activated:Connect(function()api.setBossAutoQuest(not cfg.bossAutoQuest)end))
end
chakraButton.Parent=pages['Farm Settings'];chakraButton.Position=UDim2.fromOffset(18,155)
local navigationBar=build('Frame',panel,{Name='Navigation',Position=UDim2.fromOffset(14,62),Size=UDim2.fromOffset(115,340),BackgroundTransparency=1,BorderSizePixel=0})
build('UIListLayout',navigationBar,{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
build('Frame',panel,{Position=UDim2.fromOffset(138,62),Size=UDim2.fromOffset(1,340),BackgroundColor3=Color3.fromRGB(53,46,67),BorderSizePixel=0})
do
 local badge=build('TextLabel',panel,{Text=api.revision..'   /   Game '..game.PlaceVersion,Position=UDim2.fromOffset(342,10),Size=UDim2.fromOffset(154,30),BackgroundTransparency=1,TextColor3=Color3.fromRGB(179,165,205),Font=Enum.Font.GothamMedium,TextSize=13})
 for i,name in ipairs({'Hide','Close'})do
  local b=build('TextButton',panel,{Text=name,Position=UDim2.fromOffset(496+(i-1)*62,10),Size=UDim2.fromOffset(56,30),BackgroundColor3=Color3.fromRGB(40,35,54),TextColor3=Color3.fromRGB(228,222,241),Font=Enum.Font.GothamMedium,TextSize=12,BorderSizePixel=0})
  build('UICorner',b,{CornerRadius=UDim.new(0,7)})
  table.insert(connections,b.Activated:Connect(function()if i==1 then gui.Enabled=false else api.destroy()end end))
 end
end
for i,name in ipairs({'Farm','Farm Options','PvP','Stats','Titles','Guides','Others','Farm Settings'})do
 local button=build('TextButton',navigationBar,{Text=name=='Farm Settings'and'Settings'or name,LayoutOrder=i,Size=UDim2.fromOffset(114,37),BackgroundColor3=Color3.fromRGB(34,32,43),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=12,BorderSizePixel=0})
 build('UICorner',button,{CornerRadius=UDim.new(0,6)});tabs[name]=button
 table.insert(connections,button.Activated:Connect(function()
  for key,page in pairs(pages)do if key~='Quest'and key~='Boss'then
   page.Visible=key==name
   TweenService:Create(tabs[key],TweenInfo.new(.09),{BackgroundColor3=key==name and Color3.fromRGB(103,61,153)or Color3.fromRGB(34,32,43)}):Play()
  end end
 end))
end
tabs.Farm.BackgroundColor3=Color3.fromRGB(103,61,153)
local general=pages['Farm Settings']
for i,name in ipairs({'Illegal','Legit'})do
 local button=build('TextButton',general,{Text=name,Position=UDim2.fromOffset(18+(i-1)*231,51),Size=UDim2.fromOffset(223,32),BackgroundColor3=Color3.fromRGB(34,32,43),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=14,BorderSizePixel=0})
 build('UICorner',button,{CornerRadius=UDim.new(0,6)});route.ground.modeButtons[name]=button
 table.insert(connections,button.Activated:Connect(function()api.setGameplayMode(name)end))
end

distanceLabel=build('TextLabel',general,{Text='',Position=UDim2.fromOffset(18,94),Size=UDim2.new(1,-36,0,26),BackgroundTransparency=1,TextColor3=Color3.fromRGB(220,220,230),Font=Enum.Font.Gotham,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left})
local slider=build('Frame',general,{Position=UDim2.fromOffset(25,127),Size=UDim2.new(1,-50,0,7),BackgroundColor3=Color3.fromRGB(48,45,58),BorderSizePixel=0,Active=true})
sliderFill=build('Frame',slider,{Size=UDim2.new(),BackgroundColor3=Color3.fromRGB(145,93,204),BorderSizePixel=0})
sliderKnob=build('Frame',slider,{Size=UDim2.fromOffset(14,14),BackgroundColor3=Color3.fromRGB(220,200,245),BorderSizePixel=0,Active=true})
build('UICorner',sliderKnob,{CornerRadius=UDim.new(1,0)})
build('TextLabel',general,{Text='Attack weapon',Position=UDim2.fromOffset(18,199),Size=UDim2.new(1,-36,0,26),BackgroundTransparency=1,TextColor3=Color3.fromRGB(220,220,230),Font=Enum.Font.Gotham,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left})
for slot=1,2 do
 local button=build('TextButton',general,{Text=slot==1 and'1 · Melee'or'2 · Weapon',Position=UDim2.fromOffset(18+(slot-1)*231,230),Size=UDim2.fromOffset(223,36),BackgroundColor3=Color3.fromRGB(34,32,43),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0})
 build('UICorner',button,{CornerRadius=UDim.new(0,6)});slotButtons[slot]=button
 table.insert(connections,button.Activated:Connect(function()api.setWeaponSlot(slot)end))
end
keyButton=build('TextButton',general,{Text='',Position=UDim2.fromOffset(18,291),Size=UDim2.fromOffset(223,36),BackgroundColor3=Color3.fromRGB(49,40,65),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0})
build('UICorner',keyButton,{CornerRadius=UDim.new(0,6)})
table.insert(connections,keyButton.Activated:Connect(function()capturingKey=not capturingKey;paint()end))
airButton=build('TextButton',general,{Text='',Position=UDim2.fromOffset(249,291),Size=UDim2.fromOffset(223,36),BackgroundColor3=Color3.fromRGB(49,40,65),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0})
build('UICorner',airButton,{CornerRadius=UDim.new(0,6)})
table.insert(connections,airButton.Activated:Connect(function()api.setAirSkills(not cfg.airSkills)end))
do
build('TextLabel',general,{Text='Discord Webhook · Legendary+',Position=UDim2.fromOffset(18,351),Size=UDim2.new(1,-36,0,26),BackgroundTransparency=1,TextColor3=Color3.fromRGB(220,220,230),Font=Enum.Font.GothamBold,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left})
local webhookInput=build('TextBox',general,{Text='',PlaceholderText=cfg.webhookUrl~=''and'Webhook saved · click to replace'or'Paste Discord webhook URL',Position=UDim2.fromOffset(18,384),Size=UDim2.new(1,-36,0,36),BackgroundColor3=Color3.fromRGB(34,32,43),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.Gotham,TextSize=12,ClearTextOnFocus=false,BorderSizePixel=0})
build('UICorner',webhookInput,{CornerRadius=UDim.new(0,6)})
local webhookButton=build('TextButton',general,{Text=cfg.webhookEnabled and'Notifications: ON'or'Notifications: OFF',Position=UDim2.fromOffset(18,432),Size=UDim2.fromOffset(223,36),BackgroundColor3=Color3.fromRGB(103,61,153),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0})
build('UICorner',webhookButton,{CornerRadius=UDim.new(0,6)});dropWebhook.button=webhookButton
local testWebhookButton=build('TextButton',general,{Text='Test Notification',Position=UDim2.fromOffset(249,432),Size=UDim2.fromOffset(223,36),BackgroundColor3=Color3.fromRGB(49,40,65),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0})
build('UICorner',testWebhookButton,{CornerRadius=UDim.new(0,6)})
table.insert(connections,testWebhookButton.Activated:Connect(function()api.testWebhook('legendary')end))
dropWebhook.label=build('TextLabel',general,{Text='',Position=UDim2.fromOffset(18,478),Size=UDim2.new(1,-36,0,38),BackgroundTransparency=1,TextColor3=Color3.fromRGB(195,180,215),Font=Enum.Font.Gotham,TextSize=12,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left})
table.insert(connections,webhookInput.FocusLost:Connect(function()
 if webhookInput.Text~=''then api.setWebhookUrl(webhookInput.Text)end
 webhookInput.Text='';webhookInput.PlaceholderText=cfg.webhookUrl~=''and'Webhook saved · click to replace'or'Paste Discord webhook URL'
end))
table.insert(connections,webhookButton.Activated:Connect(function()
 api.setWebhookEnabled(not cfg.webhookEnabled);webhookButton.Text=cfg.webhookEnabled and'Notifications: ON'or'Notifications: OFF'
end))
end
-- Jugadores disponibles; una sola seleccion activa para mantener el objetivo.
local pvpPage=pages.PvP
pvpToggle=build('TextButton',pvpPage,{Text='',Position=UDim2.fromOffset(18,51),Size=UDim2.fromOffset(223,38),BackgroundColor3=Color3.fromRGB(103,61,153),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=14,BorderSizePixel=0})
build('UICorner',pvpToggle,{CornerRadius=UDim.new(0,6)})
table.insert(connections,pvpToggle.Activated:Connect(function()api.setPvPEnabled(not pvp.enabled)end))
pvpHint=build('TextLabel',pvpPage,{Text='OFF',Position=UDim2.fromOffset(18,126),Size=UDim2.new(1,-36,0,30),BackgroundTransparency=1,TextColor3=Color3.fromRGB(195,180,215),Font=Enum.Font.Gotham,TextSize=12,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left})
local playerList=build('ScrollingFrame',pvpPage,{Position=UDim2.fromOffset(18,164),Size=UDim2.new(1,-36,0,162),CanvasSize=UDim2.new(),ScrollBarThickness=3,ScrollBarImageColor3=Color3.fromRGB(154,107,210),BackgroundTransparency=1,BorderSizePixel=0})
refreshPvP=function()
 for _,connection in ipairs(pvpListConnections)do connection:Disconnect()end;table.clear(pvpListConnections)
 for _,child in ipairs(playerList:GetChildren())do child:Destroy()end
 local list=Players:GetPlayers();table.sort(list,function(a,b)return a.Name:lower()<b.Name:lower()end)
 local index=0
 for _,other in ipairs(list)do if other~=player then
  local selected=other.UserId==cfg.pvpTarget
  local button=build('TextButton',playerList,{Text=(selected and'[x] 'or'[ ] ')..other.DisplayName..'  @'..other.Name,Position=UDim2.fromOffset(0,index*39),Size=UDim2.new(1,-8,0,33),BackgroundColor3=selected and Color3.fromRGB(103,61,153)or Color3.fromRGB(34,32,43),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.Gotham,TextSize=12,BorderSizePixel=0})
  build('UICorner',button,{CornerRadius=UDim.new(0,6)})
  table.insert(pvpListConnections,button.Activated:Connect(function()api.setPvPTarget(other.UserId)end));index+=1
 end end
 playerList.CanvasSize=UDim2.fromOffset(0,index*39)
end
refreshPvP()
table.insert(connections,Players.PlayerAdded:Connect(function()refreshPvP()end))
table.insert(connections,Players.PlayerRemoving:Connect(function(other)
 if cfg.pvpTarget==other.UserId then pvp.message='Target left the server'end
 task.defer(function()if alive then refreshPvP()end end)
end))
local pvpPaintAt=0
table.insert(connections,RunService.Heartbeat:Connect(function()
 if not pvp.enabled or os.clock()-pvpPaintAt<.25 then return end
 pvpPaintAt=os.clock();pvpPoint(player.Character,500,false);paint()
end))
do
 local page=pages.PvP;local eq=skillCycle.equipment
 build('TextLabel',page,{Text='Equipment Presets',Position=UDim2.fromOffset(18,347),Size=UDim2.new(1,-36,0,28),BackgroundTransparency=1,TextColor3=Color3.fromRGB(215,200,235),Font=Enum.Font.GothamBold,TextSize=14,TextXAlignment=Enum.TextXAlignment.Left})
 eq.buttons={}
 for n=1,3 do
  local b=build('TextButton',page,{Text='Slot '..n,Position=UDim2.fromOffset(18+(n-1)*154,384),Size=UDim2.fromOffset(146,34),BackgroundColor3=cfg.equipmentSlot==n and Color3.fromRGB(103,61,153)or Color3.fromRGB(34,32,43),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0})
  build('UICorner',b,{CornerRadius=UDim.new(0,6)});eq.buttons[n]=b
  table.insert(connections,b.Activated:Connect(function()api.selectEquipmentSlot(n)end))
 end
 for n,label in ipairs({'Save Slot','Load Slot'})do
  local b=build('TextButton',page,{Text=label,Position=UDim2.fromOffset(18+(n-1)*231,610),Size=UDim2.fromOffset(223,36),BackgroundColor3=Color3.fromRGB(49,40,65),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0})
  build('UICorner',b,{CornerRadius=UDim.new(0,6)})
  table.insert(connections,b.Activated:Connect(function()if n==1 then api.saveEquipmentPreset()else api.loadEquipmentPreset()end end))
 end
 local nativeAssets=requireGame(client.ui.assets)
 local skillBar=build('ScrollingFrame',page,{Name='PresetSkills',Position=UDim2.fromOffset(18,430),Size=UDim2.new(1,-36,0,70),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=Color3.fromRGB(154,107,210),ScrollingDirection=Enum.ScrollingDirection.X,CanvasSize=UDim2.new()})
 local wardrobe=build('ScrollingFrame',page,{Name='PresetWardrobe',Position=UDim2.fromOffset(18,504),Size=UDim2.new(1,-36,0,72),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=Color3.fromRGB(154,107,210),ScrollingDirection=Enum.ScrollingDirection.X,CanvasSize=UDim2.new()})
 local caption=build('TextLabel',page,{Text='',Position=UDim2.fromOffset(18,580),Size=UDim2.new(1,-36,0,23),BackgroundTransparency=1,TextColor3=Color3.fromRGB(210,195,230),Font=Enum.Font.Gotham,TextSize=12,TextTruncate=Enum.TextTruncate.AtEnd,TextXAlignment=Enum.TextXAlignment.Left})
 local function drawBar(frame,entries,size)
  for _,child in ipairs(frame:GetChildren())do child:Destroy()end
  frame.CanvasPosition=Vector2.zero;frame.CanvasSize=UDim2.fromOffset(#entries*(size+3),0)
  for n,entry in ipairs(entries)do
   local cell=build('Frame',frame,{Name=entry.key,Position=UDim2.fromOffset((n-1)*(size+3),2),Size=UDim2.fromOffset(size,size),BackgroundColor3=Color3.fromRGB(27,24,35),BackgroundTransparency=.1,BorderSizePixel=0})
   build('UICorner',cell,{CornerRadius=UDim.new(.5,0)})
   build('UIStroke',cell,{Color=Color3.fromRGB(144,111,188),Transparency=entry.id==''and.8 or.25,Thickness=1})
   local uri=''
   if entry.icon~=''then local content=nativeAssets.path(entry.icon);uri=typeof(content)=='Content'and(content.Uri or'')or''end
   build('ImageLabel',cell,{Name='Icon',Image=uri,BackgroundTransparency=1,Position=UDim2.fromOffset(3,3),Size=UDim2.new(1,-6,1,-6),ScaleType=Enum.ScaleType.Fit})
   build('TextLabel',cell,{Text=entry.key,BackgroundColor3=Color3.fromRGB(10,9,14),BackgroundTransparency=.12,Position=UDim2.new(0,-1,1,-6),Size=UDim2.new(1,2,0,17),TextColor3=Color3.fromRGB(240,235,250),Font=Enum.Font.GothamBold,TextSize=entry.key=='RMB+E'and 9 or 11,BorderSizePixel=0})
   cell.MouseEnter:Connect(function()caption.Text=entry.key..' · '..(entry.id~=''and entry.name or'Empty')end)
  end
 end
 eq.renderPreview=function()
  local snap=cfg.equipmentPresets[tostring(cfg.equipmentSlot)]
  local bar,clothes=eq.preview(snap)
  drawBar(skillBar,bar,38);drawBar(wardrobe,clothes,49)
  caption.Text='Slot '..cfg.equipmentSlot..(snap and' · Saved equipment'or' · Empty')
 end
 eq.renderPreview()
 eq.statusLabel=build('TextLabel',page,{Text='Ready',Position=UDim2.fromOffset(18,650),Size=UDim2.new(1,-36,0,28),BackgroundTransparency=1,TextColor3=Color3.fromRGB(195,180,215),Font=Enum.Font.Gotham,TextSize=12,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left})
end
;(function()
 local page=pages.Titles
 local summary=build('TextLabel',page,{Name='TitlesSummary',Text='',Position=UDim2.fromOffset(18,51),Size=UDim2.new(1,-36,0,30),BackgroundTransparency=1,TextColor3=Color3.fromRGB(225,212,245),Font=Enum.Font.GothamBold,TextSize=15,TextXAlignment=Enum.TextXAlignment.Left})
 local list=build('Frame',page,{Name='OriginalTitleList',Position=UDim2.fromOffset(18,90),Size=UDim2.new(1,-40,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1})
 build('UIListLayout',list,{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
 local order=0
 for _,category in ipairs(api.titleTracker.config.CATEGORIES)do
  order+=1
  build('TextLabel',list,{Name='Category_'..category.id,LayoutOrder=order,Text=category.label,Size=UDim2.new(1,0,0,27),BackgroundTransparency=1,TextColor3=Color3.fromRGB(175,140,222),Font=Enum.Font.GothamBold,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left})
  for _,definition in ipairs(api.titleTracker.config.LIST)do if definition.category==category.id then
   order+=1
   local color=api.titleTracker.config.tier(definition).color
   local row=build('Frame',list,{Name='Title_'..definition.id,LayoutOrder=order,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=Color3.fromRGB(28,25,35),BorderSizePixel=0})
   build('UICorner',row,{CornerRadius=UDim.new(0,7)})
   build('UIPadding',row,{PaddingTop=UDim.new(0,9),PaddingBottom=UDim.new(0,9),PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)})
   build('UIListLayout',row,{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder})
   local function label(name,text,size,index,tint)
    return build('TextLabel',row,{Name=name,Text=text,LayoutOrder=index,Size=UDim2.new(1,0,0,size+3),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,TextColor3=tint,Font=Enum.Font.Gotham,TextSize=size,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top})
   end
   local name=label('TitleName',definition.name,14,1,color);name.Font=Enum.Font.GothamBold
   local status=label('Status','',11,2,Color3.fromRGB(205,194,220))
   label('Requirement',api.titleTracker.requirement(definition),12,3,Color3.fromRGB(225,221,232))
   local progress=label('Progress','',11,4,Color3.fromRGB(185,175,200))
   local track=build('Frame',row,{Name='ProgressTrack',LayoutOrder=5,Size=UDim2.new(1,0,0,4),BackgroundColor3=Color3.fromRGB(50,45,60),BorderSizePixel=0})
   local fill=build('Frame',track,{Name='Fill',Size=UDim2.fromScale(0,1),BackgroundColor3=color,BorderSizePixel=0})
   api.titleTracker.rows[definition.id]={status=status,progress=progress,track=track,fill=fill}
  end end
 end
 function api.titleTracker.render()
  local snapshot=api.titleTracker.snapshot();summary.Text='Titles '..snapshot.unlocked..' / '..snapshot.total
  for _,entry in ipairs(snapshot.rows)do
   local row=api.titleTracker.rows[entry.id]
   row.status.Text=entry.unlocked and(entry.equipped and'UNLOCKED · EQUIPPED'or'UNLOCKED')or'LOCKED'
   if entry.shown then row.status.Text..=' · SHOWN'end
   row.track.Visible=type(entry.current)=='number'and type(entry.goal)=='number'and entry.goal>0
   if row.track.Visible then
    local current=entry.current;local display=entry.category=='time'and string.format('%.2f',current)or tostring(math.floor(current))
    row.progress.Text=display..' / '..entry.goal..(entry.category=='time'and' hours'or'')
    row.fill.Size=UDim2.fromScale(math.clamp(current/entry.goal,0,1),1)
   else row.progress.Text=entry.soon and api.titleTracker.config.ARENA_SOON or''end
   row.progress.Visible=row.progress.Text~=''
  end
 end
 api.titleTracker.render()
 task.spawn(function()while alive do task.wait(1);if alive then pcall(api.titleTracker.render)end end end)
end)()
-- Guias basadas en los requisitos originales; no cambian el equipo ni el progreso.
;(function()
 local methods={rank='Complete the Academy / Hokaje promotion requirements. Level alone does not grant the title.',missions='Repeat completed missions. A boss kill without its accepted mission does not count as a completed mission.',s_rank='Accept an S-rank mission, defeat its target and wait for server-confirmed completion.',bosses='Defeat normal bosses; the server title counter confirms credit.',beasts='Defeat Kuromu. This title uses the Kuromu counter, not every raid boss.',hours='Accumulate in-game playtime. This is total playtime, not this Hub session.',arena_kills='Arena progression is marked Coming Soon in the original title config.',arena_streak='Arena progression is marked Coming Soon in the original title config.',arena_wins='Arena progression is marked Coming Soon in the original title config.',clan_first='Join the weekly #1 clan and meet the weekly prestige minimum. The title expires at the weekly reset.',clan_podium='Join the weekly #2 or #3 clan and meet the weekly prestige minimum. The title expires at the weekly reset.',tester='Granted through the game tester group role or by developers; normal farming does not unlock it.',creator='Requires Content Creator status approved by the game team.',developer='Reserved for members of the game development team.'}
 function api.getGuide(kind)
  local cards={}
  if kind=='Leveling'then
   cards[#cards+1]={name='Fast leveling route',text='Choose the highest unlocked mission you can finish reliably. Compare XP per full minute including travel, accepting and respawn; a higher rank is not always faster. The following levels are native minimums, not a measured fastest-route guarantee.'}
   for _,rank in ipairs(quests.RANKS)do cards[#cards+1]={name='Lv '..rank.level..'+ · Rank '..rank.id,text=(rank.goal=='collect'and'Collection missions'or(rank.goal=='boss'and'Boss missions'or'Combat missions'))..' · Configured XP '..rank.xp..(rank.xp_max and('–'..rank.xp_max)or'')..'. Actual rewards depend on the specific mission and game modifiers.'}end
   cards[#cards+1]={name='Reduce wasted time',text='Stay near the mission targets, finish the accepted mission before switching, and use a lower rank if deaths or long walks reduce XP per minute. At S rank, accept the matching boss quest before defeating the boss.'}
   cards[#cards+1]={name='Equipment and stats',text='Use available damaging skills and a sustainable chakra supply. Ninjutsu increases jutsu damage; Taijutsu and Weapon improve their respective attacks. Owned XP titles can help PvE leveling; use the original title menu to equip up to three.'}
   for _,rank in ipairs(ninjaRank.RANKS)do local r=rank.requirement;if r then local parts={'Level '..tostring(r.level or 0),'Completed missions '..tostring(r.missions or 0)};for _,letter in ipairs(ninjaRank.LETTERS)do if r.letters and r.letters[letter]then parts[#parts+1]=letter..' missions: '..r.letters[letter]end end;for _,trial in ipairs(r.trials or{})do for _,d in ipairs(ninjaRank.TRIALS)do if d.id==trial then parts[#parts+1]=d.text end end end;cards[#cards+1]={name='Promotion · '..rank.name,text=table.concat(parts,' · ')}end end
  elseif kind=='Titles'then
   for _,entry in ipairs(api.getTitlesProgress().rows)do local d=api.titleTracker.config.get(entry.id);cards[#cards+1]={name=entry.name..(entry.unlocked and' · UNLOCKED'or' · LOCKED'),text=entry.requirement..'\n'..(methods[d.need]or'Follow the original game requirement; no automatic unlock is assumed.')}end
  elseif kind=='Boss Map'then
   cards[#cards+1]={name='Real scene · observed boss locations',text='Open an overhead view of the loaded game scene. Numbered markers use actual boss positions or loaded lair markers. Missing positions are listed as unverified. This is not a fictional map; streamed-out scenery may be incomplete. Close the map to restore your camera and farm.'}
   for _,entry in ipairs(api.getBossMapLocations())do cards[#cards+1]={name=entry.name..' · Lv '..entry.level,text=entry.at and string.format('Observed coordinates: X %.0f · Y %.0f · Z %.0f',entry.at.X,entry.at.Y,entry.at.Z)or'Position not loaded / not verified in this place. No marker is invented.'}end
  end
  return cards
 end
 function api.getBossMapLocations()
  local result={};local folder=workspace:FindFirstChild('bosses')
  for _,d in ipairs(bossCatalog)do
   local object=folder and folder:FindFirstChild(d.name)
   if not object and d.lair then object=workspace:FindFirstChild(d.lair,true)end
   if not object and d.category=='raid'then object=workspace:FindFirstChild(d.name)end
   local at=object and position(object)
   result[#result+1]={id=d.id,name=d.name,level=d.level,at=at}
  end
  return result
 end
 local page=pages.Guides;local buttons={};local list=build('Frame',page,{Name='GuideCards',Position=UDim2.fromOffset(18,99),Size=UDim2.new(1,-40,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1})
 build('UIListLayout',list,{Padding=UDim.new(0,9),SortOrder=Enum.SortOrder.LayoutOrder})
 local function show(kind)
  for _,child in ipairs(list:GetChildren())do if child:IsA('GuiObject')then child:Destroy()end end
  for key,button in pairs(buttons)do button.BackgroundColor3=key==kind and Color3.fromRGB(103,61,153)or Color3.fromRGB(40,34,51)end
  for index,card in ipairs(api.getGuide(kind))do
   local row=build('Frame',list,{LayoutOrder=index,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=Color3.fromRGB(28,25,35),BorderSizePixel=0})
   build('UICorner',row,{CornerRadius=UDim.new(0,7)});build('UIPadding',row,{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,10),PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)})
   build('UIListLayout',row,{Padding=UDim.new(0,7),SortOrder=Enum.SortOrder.LayoutOrder})
   build('TextLabel',row,{Text=card.name,LayoutOrder=1,Size=UDim2.new(1,0,0,19),AutomaticSize=Enum.AutomaticSize.Y,TextWrapped=true,BackgroundTransparency=1,TextColor3=Color3.fromRGB(195,164,239),Font=Enum.Font.GothamBold,TextSize=14,TextXAlignment=Enum.TextXAlignment.Left})
   build('TextLabel',row,{Text=card.text,LayoutOrder=2,Size=UDim2.new(1,0,0,17),AutomaticSize=Enum.AutomaticSize.Y,TextWrapped=true,BackgroundTransparency=1,TextColor3=Color3.fromRGB(222,215,232),Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left})
   if kind=='Boss Map'and index==1 then
    local open=build('TextButton',row,{Text='OPEN REAL BOSS MAP',LayoutOrder=3,Size=UDim2.new(1,0,0,32),BackgroundColor3=Color3.fromRGB(103,61,153),TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamBold,TextSize=12,BorderSizePixel=0})
    open.Activated:Connect(function()api.openBossMap()end)
   end
  end
  page.CanvasPosition=Vector2.zero
 end
 for i,kind in ipairs({'Leveling','Titles','Boss Map'})do
  local b=build('TextButton',page,{Text=kind,Position=UDim2.fromOffset(18+(i-1)*153,51),Size=UDim2.fromOffset(145,33),BackgroundColor3=Color3.fromRGB(40,34,51),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0});buttons[kind]=b
  build('UICorner',b,{CornerRadius=UDim.new(0,6)});table.insert(connections,b.Activated:Connect(function()show(kind)end))
 end
 show('Leveling')
 local capture
 function api.closeBossMap(resume)
  if not capture then return end
  local saved=capture;capture=nil
  RunService:UnbindFromRenderStep('ZoKGuideMap')
  saved.overlay:Destroy()
  for object,enabled in pairs(saved.guis)do if object.Parent then object.Enabled=enabled end end
  local camera=workspace.CurrentCamera;camera.CameraType=saved.kind;camera.CameraSubject=saved.subject;camera.CFrame=saved.cf;camera.FieldOfView=saved.fov
  if resume~=false and alive then running=saved.running;mode=saved.mode;paint()end
 end
 function api.openBossMap()
  api.closeBossMap();local entries=api.getBossMapLocations();local points={}
  for _,e in ipairs(entries)do if e.at and math.abs(e.at.Y)<1000 then points[#points+1]=e end end
  if #points==0 then return false,'No verified boss locations loaded'end
  local camera=workspace.CurrentCamera
  capture={running=running,mode=mode,kind=camera.CameraType,subject=camera.CameraSubject,cf=camera.CFrame,fov=camera.FieldOfView,guis={}}
  running=false;stopMove()
  for _,g in ipairs(player.PlayerGui:GetChildren())do if g:IsA('ScreenGui')then capture.guis[g]=g.Enabled;g.Enabled=false end end
  local overlay=Instance.new('ScreenGui');overlay.Name='ZoKRealBossMap';overlay.IgnoreGuiInset=true;overlay.ResetOnSpawn=false;overlay.DisplayOrder=1000;overlay.Parent=player.PlayerGui;capture.overlay=overlay
  local min,max=Vector3.new(math.huge,0,math.huge),Vector3.new(-math.huge,0,-math.huge)
  for _,e in ipairs(points)do min=Vector3.new(math.min(min.X,e.at.X),0,math.min(min.Z,e.at.Z));max=Vector3.new(math.max(max.X,e.at.X),0,math.max(max.Z,e.at.Z))end
  local center=(min+max)*.5;local span=math.max(max.X-min.X,max.Z-min.Z)+1000
  local height=span/(2*math.tan(math.rad(70)*.5))
  local cf=CFrame.lookAt(center+Vector3.new(0,height,0),center,Vector3.new(0,0,-1))
  local bar=build('Frame',overlay,{Size=UDim2.new(1,0,0,62),BackgroundColor3=Color3.fromRGB(14,11,22),BorderSizePixel=0})
  build('TextLabel',bar,{Text='SHINOBI ORIGINS · REAL SCENE BOSS MAP',Position=UDim2.fromOffset(24,10),Size=UDim2.new(1,-200,0,24),BackgroundTransparency=1,TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamBold,TextSize=19,TextXAlignment=Enum.TextXAlignment.Left})
  build('TextLabel',bar,{Text='NORTH ↑  ·  Observed locations, not guaranteed spawn centers · Unloaded scenery may be missing',Position=UDim2.fromOffset(24,35),Size=UDim2.new(1,-36,0,18),BackgroundTransparency=1,TextColor3=Color3.fromRGB(190,175,215),Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left})
  local close=build('TextButton',bar,{Text='CLOSE MAP',Position=UDim2.new(1,-150,0,10),Size=UDim2.fromOffset(130,30),BackgroundColor3=Color3.fromRGB(103,61,153),TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamBold,TextSize=12,BorderSizePixel=0});close.Activated:Connect(function()api.closeBossMap()end)
  local markers={}
  for i,e in ipairs(points)do local label=build('TextLabel',overlay,{Text=i..' · '..e.name,Size=UDim2.fromOffset(150,27),AnchorPoint=Vector2.new(.5,.5),BackgroundColor3=Color3.fromRGB(24,17,36),BackgroundTransparency=.12,TextColor3=Color3.new(1,1,1),TextStrokeTransparency=.7,Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0});build('UICorner',label,{CornerRadius=UDim.new(0,5)});markers[#markers+1]={label=label,at=e.at}end
  local missing={};for _,e in ipairs(entries)do if not e.at then missing[#missing+1]=e.name end end
  build('TextLabel',overlay,{Text=#missing>0 and('NOT VERIFIED IN THIS PLACE: '..table.concat(missing,' · '))or'All listed positions verified in this scene',Position=UDim2.new(0,0,1,-34),Size=UDim2.new(1,0,0,34),BackgroundColor3=Color3.fromRGB(14,11,22),TextColor3=Color3.fromRGB(230,218,245),Font=Enum.Font.Gotham,TextSize=12,BorderSizePixel=0})
  RunService:BindToRenderStep('ZoKGuideMap',Enum.RenderPriority.Camera.Value+5,function()
   camera.CameraType=Enum.CameraType.Scriptable;camera.FieldOfView=70;camera.CFrame=cf
   for _,m in ipairs(markers)do local at,visible=camera:WorldToViewportPoint(m.at);m.label.Visible=visible;m.label.Position=UDim2.fromOffset(at.X,at.Y)end
  end)
  task.delay(120,function()if capture and capture.overlay==overlay then api.closeBossMap()end end)
  return true
 end
end)()
local skillPage=pages['Farm Options']
skillsToggle=build('TextButton',skillPage,{Text='',Position=UDim2.fromOffset(18,51),Size=UDim2.new(1,-36,0,38),BackgroundColor3=Color3.fromRGB(103,61,153),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=14,BorderSizePixel=0})
build('UICorner',skillsToggle,{CornerRadius=UDim.new(0,6)})
table.insert(connections,skillsToggle.Activated:Connect(function()api.setAutoSkills(not cfg.autoSkills)end))
for i,key in ipairs(skillKeys)do
 local button=build('TextButton',skillPage,{Text=key=='RMB+E'and'RMB + E'or key,Position=UDim2.fromOffset(18+((i-1)%4)*115,112+math.floor((i-1)/4)*46),Size=UDim2.fromOffset(108,37),BackgroundColor3=Color3.fromRGB(49,40,65),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=14,BorderSizePixel=0})
 build('UICorner',button,{CornerRadius=UDim.new(0,6)});skillButtons[key]=button
 table.insert(connections,button.Activated:Connect(function()api.setSkillSelected(key,not cfg.skills[key])end))
end
skillsHint=build('TextLabel',skillPage,{Text='',Position=UDim2.fromOffset(18,219),Size=UDim2.new(1,-36,0,52),BackgroundTransparency=1,TextColor3=Color3.fromRGB(195,180,215),Font=Enum.Font.Gotham,TextSize=12,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left})
manualAimToggle=build('TextButton',skillPage,{Text='',Position=UDim2.fromOffset(18,535),Size=UDim2.fromOffset(223,38),BackgroundColor3=Color3.fromRGB(103,61,153),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=14,BorderSizePixel=0})
build('UICorner',manualAimToggle,{CornerRadius=UDim.new(0,6)})
table.insert(connections,manualAimToggle.Activated:Connect(function()api.setManualAim(not cfg.manualAim)end))
travelModes.container=skillPage
for _,section in ipairs({{key='C',y=281},{key='Z',y=391}})do
 local key=section.key
 local button=build('TextButton',skillPage,{Text='',Position=UDim2.fromOffset(18,section.y),Size=UDim2.new(1,-36,0,34),BackgroundColor3=Color3.fromRGB(49,40,65),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=14,BorderSizePixel=0})
 build('UICorner',button,{CornerRadius=UDim.new(0,6)});travelModes.buttons[key]=button
 table.insert(connections,button.Activated:Connect(function()api.setFarmForm(key,not cfg['mode'..key..'Enabled'])end))
end
tony.button=build('TextButton',pages.Others,{Text='',Position=UDim2.fromOffset(18,51),Size=UDim2.new(1,-36,0,38),BackgroundColor3=Color3.fromRGB(103,61,153),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=14,BorderSizePixel=0})
build('UICorner',tony.button,{CornerRadius=UDim.new(0,6)})
table.insert(connections,tony.button.Activated:Connect(function()api.setAutoSusanoo(not(running and mode=='tony'))end))
local visuals=pages.PvP
espToggle=build('TextButton',visuals,{Text='',Position=UDim2.fromOffset(249,51),Size=UDim2.fromOffset(223,38),BackgroundColor3=Color3.fromRGB(103,61,153),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=14,BorderSizePixel=0})
build('UICorner',espToggle,{CornerRadius=UDim.new(0,6)})
table.insert(connections,espToggle.Activated:Connect(function()api.setPlayerESP(not cfg.playerEsp)end))
build('TextLabel',visuals,{Text='PvP ON',Position=UDim2.fromOffset(18,97),Size=UDim2.fromOffset(140,25),BackgroundTransparency=1,TextColor3=Color3.fromRGB(244,110,137),Font=Enum.Font.GothamBold,TextSize=13})
build('TextLabel',visuals,{Text='PvP OFF',Position=UDim2.fromOffset(170,97),Size=UDim2.fromOffset(140,25),BackgroundTransparency=1,TextColor3=Color3.fromRGB(110,214,177),Font=Enum.Font.GothamBold,TextSize=13})
build('TextLabel',visuals,{Text='Unknown',Position=UDim2.fromOffset(322,97),Size=UDim2.fromOffset(140,25),BackgroundTransparency=1,TextColor3=Color3.fromRGB(180,180,195),Font=Enum.Font.GothamBold,TextSize=13})
local statsPage=pages.Stats
statsToggle=build('TextButton',statsPage,{Text='',Position=UDim2.fromOffset(18,51),Size=UDim2.new(1,-36,0,38),BackgroundColor3=Color3.fromRGB(103,61,153),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.GothamBold,TextSize=14,BorderSizePixel=0})
build('UICorner',statsToggle,{CornerRadius=UDim.new(0,6)})
table.insert(connections,statsToggle.Activated:Connect(function()api.setAutoStats(not cfg.autoStats)end))
statsPoints=build('TextLabel',statsPage,{Text='',Position=UDim2.fromOffset(18,97),Size=UDim2.new(1,-36,0,25),BackgroundTransparency=1,TextColor3=Color3.fromRGB(205,195,225),Font=Enum.Font.Gotham,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left})
for i,stat in ipairs(progression.STATS)do
 local button=build('TextButton',statsPage,{Text='',Position=UDim2.fromOffset(18+((i-1)%2)*231,131+math.floor((i-1)/2)*52),Size=UDim2.fromOffset(223,45),BackgroundColor3=Color3.fromRGB(34,32,43),TextColor3=Color3.fromRGB(235,230,245),Font=Enum.Font.Gotham,TextSize=13,BorderSizePixel=0})
 button:SetAttribute('StatName',stat.label);statsButtons[stat.id]=button;build('UICorner',button,{CornerRadius=UDim.new(0,6)})
 table.insert(connections,button.Activated:Connect(function()api.setStatSelected(stat.id,not cfg.statsSelection[stat.id])end))
end
statsHint=build('TextLabel',statsPage,{Text='',Position=UDim2.fromOffset(18,293),Size=UDim2.new(1,-36,0,35),BackgroundTransparency=1,TextColor3=Color3.fromRGB(190,180,205),Font=Enum.Font.Gotham,TextSize=12,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left})
local statsPaintAt=0
table.insert(connections,RunService.Heartbeat:Connect(function()if gui.Enabled and pages.Stats.Visible and os.clock()-statsPaintAt>=.3 then statsPaintAt=os.clock();paint()end end))
local input=game:GetService('UserInputService')
local dragging=false
local function slide(x)
 local fraction=math.clamp((x-slider.AbsolutePosition.X)/math.max(1,slider.AbsoluteSize.X),0,1)
 api.setDistance(3+fraction*(cfg.gameplayMode=='Legit'and 3 or 22))
end
for _,surface in ipairs({slider,sliderKnob})do table.insert(connections,surface.InputBegan:Connect(function(key)
 if key.UserInputType==Enum.UserInputType.MouseButton1 or key.UserInputType==Enum.UserInputType.Touch then dragging=true;slide(key.Position.X)end
end))end
table.insert(connections,input.InputChanged:Connect(function(key)if dragging and(key.UserInputType==Enum.UserInputType.MouseMovement or key.UserInputType==Enum.UserInputType.Touch)then slide(key.Position.X)end end))
table.insert(connections,input.InputEnded:Connect(function(key)if key.UserInputType==Enum.UserInputType.MouseButton1 or key.UserInputType==Enum.UserInputType.Touch then dragging=false end end))
table.insert(connections,input.InputBegan:Connect(function(key,processed)
 if key.UserInputType~=Enum.UserInputType.Keyboard then return end
 if capturingKey then
  if key.KeyCode==Enum.KeyCode.Escape then capturingKey=false;paint()
  elseif validHideKey(key.KeyCode.Name)then api.setHideKey(key.KeyCode.Name)end
  return
 end
 if not processed and not input:GetFocusedTextBox()and key.KeyCode.Name==cfg.hideKey then gui.Enabled=not gui.Enabled;if gui.Enabled then paint()end end
end))
paint()
-- Actualizacion independiente del farm y de la visibilidad del menu.
local bossRefreshAt=0
table.insert(connections,RunService.Heartbeat:Connect(function()
 if not alive or os.clock()-bossRefreshAt<.25 then return end
 bossRefreshAt=os.clock();refreshBossButtons()
end))
table.insert(connections,workspace:GetAttributeChangedSignal(quests.ALIVE_ATTRIBUTE or'bosses_alive'):Connect(function()
 if alive then refreshBossButtons(true)end
end))
local watchedBossZones=setmetatable({},{__mode='k'})
local function watchBossZone(zone)
 if watchedBossZones[zone]then return end;watchedBossZones[zone]=true
 for _,attribute in ipairs({'boss_at','active_boss'})do
  table.insert(connections,zone:GetAttributeChangedSignal(attribute):Connect(function()if alive then refreshBossButtons(true)end end))
 end
 bossTimers.at=-math.huge
end
local zones=workspace:FindFirstChild('quest_zones')
if zones then
 for _,zone in ipairs(zones:GetChildren())do watchBossZone(zone)end
 table.insert(connections,zones.ChildAdded:Connect(watchBossZone))
 table.insert(connections,zones.ChildRemoved:Connect(function()if alive then refreshBossButtons(true)end end))
end
for _,zone in ipairs(Tags:GetTagged('quest_spawn'))do watchBossZone(zone)end
table.insert(connections,Tags:GetInstanceAddedSignal('quest_spawn'):Connect(watchBossZone))
-- Cabecera y pie fijos; el contenido nunca se dibuja encima de ellos.
;(function()
 for _,name in ipairs({'Farm','Farm Options','PvP','Stats','Titles','Guides','Others','Farm Settings'})do
  local page=pages[name]
  page.Position=UDim2.fromOffset(140,62);page.Size=UDim2.fromOffset(490,342);page.ClipsDescendants=true
  for _,child in ipairs(page:GetChildren())do
   if child:IsA('GuiObject')then child.Position-=UDim2.fromOffset(0,46)end
  end
  if page:IsA('ScrollingFrame')then
   page.ScrollBarImageColor3=Color3.fromRGB(154,107,210)
   page.ScrollBarThickness=3;page.ElasticBehavior=Enum.ElasticBehavior.Never
   page.CanvasPosition=Vector2.zero
   build('UIPadding',page,{PaddingBottom=UDim.new(0,12)})
  end
 end
 travelModes.offset=46
 build('Frame',panel,{Name='FooterDivider',Position=UDim2.fromOffset(18,413),Size=UDim2.new(1,-36,0,1),BackgroundColor3=Color3.fromRGB(100,79,130),BackgroundTransparency=.55,BorderSizePixel=0})
end)()
if cfg.autoSusanoo then api.setAutoSusanoo(true)end
task.spawn(function()
 while alive do
  if running and player:GetAttribute('suzanu_game')==nil then local ok,result=pcall(mode=='tony'and tony.step or(mode=='rank'and autoRankStep or(mode=='boss'and bossStep or step)));if alive then message=ok and(result or'Ready')or('Error: '..tostring(result));if cfg.gameplayMode=='Legit'and route.goal then message=message..' | '..route.ground.status end;paint(true)end end
  task.wait(.08)
 end
end)
print('[ZoK] Shinobi Origins loaded | Auto Quest OFF')
