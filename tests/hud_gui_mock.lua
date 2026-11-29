-- Integration smoke test for the Defold HUD using a minimal mocked GUI/input API.
package.path = "./?.lua;./?/init.lua;" .. package.path
local V = {}
local function vec3(x,y,z) return setmetatable({x=x,y=y,z=z},{__add=function(a,b)return vec3(a.x+b.x,a.y+b.y,a.z+b.z)end}) end
_G.vmath = { vector3=vec3, vector4=function(x,y,z,w)return {x=x,y=y,z=z,w=w}end }
_G.hash = function(v)return v end
local exit_called=false
local settings={}
_G.sys={exit=function(code) exit_called=code==0 end,get_save_file=function(a,b)return a.."/"..b end,load=function(path)return settings[path] or {} end,save=function(path,data)settings[path]=data;return true end}
local sent = {}
_G.msg = { post=function(url,id,payload) sent[#sent+1]={url=url,id=id,payload=payload} end }
local next_id=0
local screen_width,screen_height=540,960
local window_width,window_height=540,960
local window_listener
_G.window={
  WINDOW_EVENT_RESIZED=1,
  get_safe_area=function() return {width=window_width,height=window_height} end,
  set_listener=function(listener) window_listener=listener end,
}
local function node(x,y,z,w,h,text)
  next_id=next_id+1
  local value={id=next_id,x=x or 0,y=y or 0,z=z or 0,w=w or 0,h=h or 0,value_text=text or "",enabled=true}
  return setmetatable(value,{__index=function(_,key)
    if key=="text" then error("GUI node text must be read with gui.get_text()",2) end
  end})
end
_G.gui = {
  PIVOT_W=1,PIVOT_E=2,PIVOT_NW=3,SAFE_AREA_BOTH=3,
  set_safe_area_mode=function()end,
  new_box_node=function(p,s)local n=node(p.x,p.y,p.z,s.x,s.y);return n end,
  new_pie_node=function(p,s)local n=node(p.x,p.y,p.z,s.x,s.y);n.kind="pie";return n end,
  new_text_node=function(p,t)return node(p.x,p.y,p.z,0,0,t)end,
  set_color=function()end,set_font=function()end,set_texture=function()end,play_flipbook=function()end,
  set_position=function(n,p)n.x,n.y,n.z=p.x,p.y,p.z end,
  set_size=function(n,s)n.w,n.h=s.x,s.y end,
  set_line_break=function()end,set_scale=function()end,set_pivot=function()end,set_fill_angle=function(n,a)n.fill_angle=a end,set_text=function(n,t)n.value_text=t end,
  get_text=function(n)return n.value_text end,
  set_enabled=function(n,v)n.enabled=v end,is_enabled=function(n)return n.enabled end,
  get_width=function()return screen_width end,get_height=function()return screen_height end,
  pick_node=function(n,x,y)return n.enabled and x>=n.x-n.w/2 and x<=n.x+n.w/2 and y>=n.y-n.h/2 and y<=n.y+n.h/2 end
}
local GameState=require("core.game_state")
local original_require=require
local SkillTree=require("progression.skill_tree")
local Layout=require("ui.layout")
local Specializations=require("progression.specializations")
_G.require=function(name)
  if name=="progression.skill_tree" then return SkillTree end
  if name=="ui.layout" then return Layout end
  if name=="progression.specializations" then return Specializations end
  return original_require(name)
end
dofile("main/hud.gui_script")
local self={}
init(self)
assert(self.pause_open and GameState.paused,"startup menu must pause")
on_input(self,"touch",{pressed=true,x=self.settings_bg.x,y=self.settings_bg.y})
assert(GameState.sensitivity==1.25 and settings["shattered_realms/settings"].sensitivity==1.25)
on_input(self,"touch",{pressed=true,x=self.save_bg.x,y=self.save_bg.y})
assert(sent[#sent].id=="save_now")
on_input(self,"touch",{pressed=true,x=self.resume_bg.x,y=self.resume_bg.y})
assert(not self.pause_open and not GameState.paused)
assert(self.specializations and type(self.specializations)=="table","specializations must exist before first HUD refresh")
assert(self.base and self.knob and self.open_bg and self.open_text,"HUD controls must be created")
assert(gui.get_text(self.open_text)=="II","pause entry must use its compact mobile label")
assert(#self.primary_nav==4,"primary mobile navigation must contain four sections")
assert(self.target_bar_w<=332,"ordinary target HUD must stay compact")
local status={
  hp=100,max_hp=100,level=1,xp=0,next_xp=30,gold=0,essence=0,skill_cooldown=0,
  selected_item_name="Тестовый посох",selected_rarity="common",selected_slot="weapon",
  inventory_page="1~weapon~rare~2~Тестовый посох\n2~armor~common~1~Мантия",selected_index=1,
  inventory_text="Предмет",selected_unique="",comparison_text="",hero_text="Герой",
  hero_attack=1,hero_defense=0,hero_haste=0,
  equipped_weapon_name="Пусто",equipped_weapon_rarity="common",
  equipped_armor_name="Пусто",equipped_armor_rarity="common",
  equipped_accessory_name="Пусто",equipped_accessory_rarity="common"
}
on_message(self,"hud_update",status)
status.target_title,status.target_hp,status.target_max_hp,status.target_phase="Хранитель",100,200,2
on_message(self,"hud_update",status)
assert(self.target_bar_w==442 and self.boss_phase.enabled and gui.get_text(self.boss_phase)=="ФАЗА II",
    "a newly selected boss must immediately use the wide bar and show its phase")
status.target_title,status.target_phase="Волк",nil
on_message(self,"hud_update",status)
assert(self.target_bar_w==332 and not self.boss_phase.enabled,"an ordinary target must restore the compact bar")
status.target_title=""
on_message(self,"hud_update",status)
assert(not self.selected_item_icon.enabled,"selected gear art must stay inside the closed inventory")
assert(self.primary_nav_nodes[1].enabled and self.cast_bg.enabled,"combat controls must appear after resuming")
assert(self.map_frame.kind=="pie" and self.map_bg.kind=="pie" and self.map_bg.fill_angle==360,"minimap must render as a complete circle")
assert(#self.map_details==49 and self.map_details[1].node.enabled,"minimap must include the forest terrain layer")
on_message(self,"navigation",{markers={},title="Подземелье",in_dungeon=true})
assert(not self.map_frame.enabled and not self.map_details[1].node.enabled,
    "the forest minimap must leave the screen in a dungeon")
on_message(self,"navigation",{markers={},title="Лес"})
assert(self.map_frame.enabled and self.map_details[1].node.enabled,"returning to the forest must restore the minimap")
local bag_nav=self.primary_nav[2]
on_input(self,"touch",{pressed=true,x=bag_nav.bg.x,y=bag_nav.bg.y})
assert(self.panel_open and self.page=="bag" and GameState.paused,"bottom bag navigation must open the inventory")
assert(self.selected_item_icon.enabled,"selected gear art must appear in the inventory opened from bottom navigation")
assert(not self.map_frame.enabled and not self.cast_bg.enabled,"world navigation and combat controls must leave the inventory screen clear")
assert(not self.map_details[1].node.enabled,"minimap terrain must hide while a menu is open")
assert(self.inventory_cards[2].icon.enabled and not self.inventory_cards[3].icon.enabled,
    "only slots with items must show icons")
local second_card=self.inventory_cards[2].frame
on_input(self,"touch",{pressed=true,x=second_card.x,y=second_card.y})
assert(sent[#sent].id=="inventory_select" and sent[#sent].payload.index==2,"the card must select its inventory index")
assert(not self.base.enabled and not self.knob.enabled,"movement controls must be hidden in the bag")
assert(not self.tutorial.enabled,"tutorial hints must leave the screen while a menu is open")
assert(not self.exit_bg.enabled and not self.exit_text.enabled,"save-and-exit must stay inside the pause menu")
on_input(self,"touch",{pressed=true,x=bag_nav.bg.x,y=bag_nav.bg.y})
assert(not self.panel_open and not GameState.paused,"tapping the active bottom tab must close its panel")
assert(self.map_frame.enabled and self.cast_bg.enabled,"closing inventory must restore world and combat controls")
on_input(self,"touch",{pressed=true,x=self.cast_bg.x,y=self.cast_bg.y})
assert(sent[#sent].id=="skill_cast","combat skill button must dispatch the active skill")
-- Opening the menu must expose its panel and all tabs.
on_input(self,"touch",{pressed=true,x=self.open_bg.x,y=self.open_bg.y})
assert(self.panel_open and self.panel.enabled,"menu button must open the panel")
assert(self.selected_item_icon.enabled,"selected gear art must appear inside the open inventory")
for _,key in ipairs({"tab_bag","tab_skills","tab_hero","tab_forge","tab_expedition"}) do
  assert(self[key.."_bg"].enabled and self[key.."_text"].enabled,"tab must be visible: "..key)
end
-- Every tab must be selectable without throwing and keep the panel open.
for _,key in ipairs({"tab_bag","tab_skills","tab_hero","tab_forge","tab_expedition"}) do
  on_input(self,"touch",{pressed=true,x=self[key.."_bg"].x,y=self[key.."_bg"].y})
  assert(self.panel_open,"selecting a tab must not close the menu")
end
-- Проверка двух страниц кузни, переключателя и сообщений от кнопок.
on_input(self,"touch",{pressed=true,x=self.tab_forge_bg.x,y=self.tab_forge_bg.y})
assert(self.forge_upgrade_bg.enabled and not self.forge_craft_bg.enabled)
on_input(self,"touch",{pressed=true,x=self.forge_mode_bg.x,y=self.forge_mode_bg.y})
assert(not self.forge_upgrade_bg.enabled and self.forge_craft_bg.enabled and #self.material_icons==16)
for _,entry in ipairs({{"forge_socket","socket_cycle"},{"forge_extract","enchant_extract"},{"forge_craft","material_craft"}}) do
 local n=self[entry[1].."_bg"];on_input(self,"touch",{pressed=true,x=n.x,y=n.y});assert(sent[#sent].id==entry[2])
end
-- Разломы: заблокированная и доступная кнопки.
on_input(self,"touch",{pressed=true,x=self.tab_expedition_bg.x,y=self.tab_expedition_bg.y})
local before=#sent
on_input(self,"touch",{pressed=true,x=self.rift_start_bg.x,y=self.rift_start_bg.y})
assert(#sent==before and self.panel_open)
self.rift_path_ready=true
on_input(self,"touch",{pressed=true,x=self.rift_path_bg.x,y=self.rift_path_bg.y})
assert(sent[#sent].id=="rift_path" and self.panel_open)
self.rift_ready=true
on_input(self,"touch",{pressed=true,x=self.rift_start_bg.x,y=self.rift_start_bg.y})
assert(sent[#sent].id=="rift_start" and not self.panel_open)
on_input(self,"touch",{pressed=true,x=self.open_bg.x,y=self.open_bg.y})
-- Close and exercise touch joystick start, move and release.
on_input(self,"touch",{pressed=true,x=self.close_bg.x,y=self.close_bg.y})
assert(not self.panel_open,"close button must close the menu")
-- Back opens the pause menu, where save and exit is sent to the player.
assert(on_input(self,"back",{pressed=true}) and self.pause_open and GameState.paused)
on_input(self,"touch",{pressed=true,x=self.quit_bg.x,y=self.quit_bg.y})
assert(sent[#sent].id=="save_and_exit")
on_input(self,"touch",{pressed=true,x=self.resume_bg.x,y=self.resume_bg.y})
assert(not GameState.paused)
local cx,cy=self.center.x,self.center.y
on_input(self,"touch",{pressed=true,x=cx,y=cy})
assert(self.stick_active,"touch on joystick must start movement")
on_input(self,"touch",{x=cx+self.radius*.4,y=cy})
local moved=false
for _,m in ipairs(sent) do if m.id=="move_input" and m.payload.x>0 then moved=true end end
assert(moved,"joystick movement must post a positive move_input")
on_input(self,"touch",{released=true,x=cx+self.radius*.4,y=cy})
assert(not self.stick_active,"touch release must stop joystick")
on_input(self,"touch",{touch={{id=7,pressed=true,x=cx,y=cy}}})
assert(self.stick_active and self.touch_id==7)
on_input(self,"touch",{touch={{id=8,released=true,x=cx,y=cy},{id=7,x=cx+self.radius*.5,y=cy}}})
assert(self.stick_active and self.touch_id==7)
on_input(self,"touch",{touch={{id=7,released=true,x=cx,y=cy}}})
assert(not self.stick_active and self.touch_id==nil)
local stopped=false
for _,m in ipairs(sent) do if m.id=="move_input" and m.payload.x==0 and m.payload.y==0 then stopped=true end end
assert(stopped,"joystick release must send zero movement")
_G.require=original_require
window_height=1200
window_listener(self,window.WINDOW_EVENT_RESIZED)
update(self,0)
assert(self.nav_bg.y<0 and self.status_bg.y>960,"20:9 must extend the HUD to the actual window edges")
assert(self.base.y < cy and self.radius>0,"the joystick must stay alongside the bottom navigation")
print("OK: mocked Defold HUD init, menu, five tabs, joystick, 20:9 resizing")
