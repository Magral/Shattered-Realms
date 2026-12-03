-- Integration smoke test for the Defold HUD using a minimal mocked GUI/input API.
package.path = "./?.lua;./?/init.lua;" .. package.path
local V = {}
local function vec3(x,y,z) return setmetatable({x=x,y=y,z=z},{__add=function(a,b)return vec3(a.x+b.x,a.y+b.y,a.z+b.z)end}) end
_G.vmath = { vector3=vec3, vector4=function(x,y,z,w)return {x=x,y=y,z=z,w=w}end, quat_rotation_z=function(angle)return {z=angle}end }
_G.hash = function(v)return v end
local exit_called=false
local settings={}
_G.sys={exit=function(code) exit_called=code==0 end,get_save_file=function(a,b)return a.."/"..b end,load=function(path)return settings[path] or {} end,save=function(path,data)settings[path]=data;return true end}
local sent = {}
_G.msg = { post=function(url,id,payload) sent[#sent+1]={url=url,id=id,payload=payload} end }
local next_id=0
local viewport_width,viewport_height=960,540
local function node(x,y,z,w,h,text)
  next_id=next_id+1
  return {id=next_id,x=x or 0,y=y or 0,z=z or 0,w=w or 0,h=h or 0,text=text or "",enabled=true}
end
_G.gui = {
  PIVOT_W=1,PIVOT_E=2,PIVOT_NW=3,PIEBOUNDS_ELLIPSE=1,
  new_box_node=function(p,s)local n=node(p.x,p.y,p.z,s.x,s.y);return n end,
  new_pie_node=function(p,s)local n=node(p.x,p.y,p.z,s.x,s.y);n.kind="pie";return n end,
  set_outer_bounds=function(n,v)n.outer_bounds=v end,
  set_inner_radius=function(n,v)n.inner_radius=v end,
  new_text_node=function(p,t)return node(p.x,p.y,p.z,0,0,t)end,
  set_color=function(n,color)n.color=color end,set_font=function()end,set_texture=function()end,play_flipbook=function()end,
  set_position=function(n,p)n.x,n.y,n.z=p.x,p.y,p.z end,
  set_size=function(n,s)n.w,n.h=s.x,s.y end,
  set_scale=function()end,set_pivot=function()end,set_rotation=function(n,r)n.rotation=r end,set_text=function(n,t)n.text=t end,
  set_enabled=function(n,v)n.enabled=v end,is_enabled=function(n)return n.enabled end,
  get_width=function()return viewport_width end,get_height=function()return viewport_height end,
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
assert(self.open_text.text=="Меню","menu entry must be visible and localized")
-- Opening the menu must expose its panel and all tabs.
on_input(self,"touch",{pressed=true,x=self.open_bg.x,y=self.open_bg.y})
assert(self.panel_open and self.panel.enabled,"menu button must open the panel")
for _,key in ipairs({"tab_bag","tab_skills","tab_hero","tab_forge","tab_expedition"}) do
  assert(self[key.."_bg"].enabled and self[key.."_text"].enabled,"tab must be visible: "..key)
end
-- Every tab must be selectable without throwing and keep the panel open.
for _,key in ipairs({"tab_bag","tab_skills","tab_hero","tab_forge","tab_expedition"}) do
  on_input(self,"touch",{pressed=true,x=self[key.."_bg"].x,y=self[key.."_bg"].y})
  assert(self.panel_open,"selecting a tab must not close the menu")
end
-- Карточки добычи показывают редкость и выбирают реальный предмет.
on_input(self,"touch",{pressed=true,x=self.tab_bag_bg.x,y=self.tab_bag_bg.y})
on_message(self,"hud_update",{
  hp=100,max_hp=100,level=24,xp=10,next_xp=100,gold=42,essence=7,skill_points=0,
  active_skill="mana_surge",skill_cooldown=0,inventory_count=1,selected_index=1,
  selected_item_name="Посох изумрудной чащи",selected_rarity="legendary",
  inventory_text="АТК 18 (+6) · ЗАЩ 4 (+2)",inventory_grid="1~weapon~legendary~24~Посох изумрудной чащи",
  comparison_text="АТК +6 · ЗАЩ +2",hero_text="Герой",material_counts="",
  near_altar=false,near_secret=false,familiar_unlocked=false
},nil)
assert(self.hp_fill.color.x>.85 and self.hp_fill.color.y<.25,"health bar must use the red visual-reference color")
assert(self.bag_cards[1].bg.enabled and self.bag_cards[1].meta.text:find("ЛЕГЕНД"),"inventory cards must display rarity")
assert(self.item_preview_icon.enabled and self.panel_shade.enabled,"bag must show a selected-item preview on an opaque screen")
on_input(self,"touch",{pressed=true,x=self.bag_cards[1].bg.x,y=self.bag_cards[1].bg.y})
assert(sent[#sent].id=="inventory_select" and sent[#sent].payload.index==1,"inventory card must select its item")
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
on_input(self,"touch",{touch={{id=7,x=cx+self.radius*.4,y=cy},{id=8,pressed=true,x=self.skill_icon.x,y=self.skill_icon.y}}})
assert(sent[#sent].id=="skill_cast","skill button must work while the movement stick is held")
on_input(self,"touch",{touch={{id=8,released=true,x=cx,y=cy},{id=7,x=cx+self.radius*.5,y=cy}}})
assert(self.stick_active and self.touch_id==7)
on_input(self,"touch",{touch={{id=7,released=true,x=cx,y=cy}}})
assert(not self.stick_active and self.touch_id==nil)
local stopped=false
for _,m in ipairs(sent) do if m.id=="move_input" and m.payload.x==0 and m.payload.y==0 then stopped=true end end
assert(stopped,"joystick release must send zero movement")
on_message(self,"navigation",{title="Вход в подземелье",dx=224,dy=0,markers={}},nil)
assert(self.objective_label.text:find("\n",1,true),"route panel must use readable line breaks")
assert(not self.objective_label.text:find("\\n",1,true),"route panel must not render literal escape text")
viewport_width,viewport_height=540,960
update(self,0)
assert(self.objective_bg.x>=self.objective_bg.w/2 and self.objective_bg.x<=viewport_width-self.objective_bg.w/2,"portrait route panel must stay within screen")
assert(self.objective_label.x>=self.objective_bg.x-self.objective_bg.w/2 and self.objective_label.y<=self.objective_bg.y+self.objective_bg.h/2,"route text must remain inside its card")
assert(self.map_bg.x+self.map_bg.w/2<=viewport_width,"portrait minimap must stay within screen")
assert(self.map_bg.kind=="pie" and self.map_ring.kind=="pie" and self.map_trim.kind=="pie","minimap must use round nodes and decorative rings")
assert(self.map_bg.outer_bounds==gui.PIEBOUNDS_ELLIPSE and self.map_ring.inner_radius>0 and self.map_trim.inner_radius>0,"minimap should have a circular field and hollow trim")
on_message(self,"navigation",{title="Руины",markers={{kind="world_boss",x=420,y=0},{kind="camp",x=421,y=0}},dx=0,dy=0},nil)
assert(self.map_marks[1].enabled and not self.map_marks[2].enabled,"minimap markers must stay inside the circular field")
assert(self.map_ring.enabled and self.map_trim.enabled,"minimap rings must remain visible during play")
assert(self.open_bg.x-self.open_bg.w/2>=self.objective_bg.x+self.objective_bg.w/2,"portrait menu must not overlap the route card")
assert(self.open_bg.x+self.open_bg.w/2<=self.map_bg.x-self.map_bg.w/2,"portrait menu must not overlap the minimap")
assert(self.target.y>viewport_height*.45 and self.target.y<viewport_height*.65,"portrait target label must avoid top HUD")
assert(self.dock_bg.enabled and self.nav_bag_bg.enabled,"portrait bottom navigation must be visible during play")
on_input(self,"touch",{pressed=true,x=self.nav_bag_bg.x,y=self.nav_bag_bg.y})
assert(self.panel_open and self.page=="bag" and GameState.paused,"bottom navigation must open the selected page")
assert(self.panel_frame_nodes[1].enabled and self.panel_frame_nodes[4].enabled,"open page must show its gold frame")
assert(self.profile_bg.enabled and self.stats.enabled and self.dock_bg.enabled,"top resources and bottom navigation must remain visible over a page")
assert(self.dock_bg.enabled,"bottom navigation must remain visible on an open page")
on_input(self,"touch",{pressed=true,x=self.nav_hero_bg.x,y=self.nav_hero_bg.y})
assert(self.panel_open and self.page=="hero","persistent bottom navigation must switch to the hero page")
on_input(self,"touch",{pressed=true,x=self.nav_bag_bg.x,y=self.nav_bag_bg.y})
assert(self.panel_open and self.page=="bag","persistent bottom navigation must switch back to the bag page")
local prev,equip,next_item=self.item_prev_bg,self.item_equip_bg,self.item_next_bg
assert(prev.enabled and equip.enabled and next_item.enabled,"bag actions must be visible with the selected item")
assert(prev.y==equip.y and equip.y==next_item.y,"bag actions must share one uncluttered action row")
assert(prev.x+prev.w/2<equip.x-equip.w/2 and equip.x+equip.w/2<next_item.x-next_item.w/2,"bag action buttons must not overlap")
on_input(self,"touch",{pressed=true,x=self.close_bg.x,y=self.close_bg.y})
assert(not self.panel_open and self.dock_bg.enabled,"closing a page must restore the bottom navigation")
assert(not self.panel_shade.enabled,"closing a page must clear its full-screen shade")
on_message(self,"hud_update",{
  hp=100,max_hp=100,level=24,xp=10,next_xp=100,gold=42,essence=7,skill_points=0,
  active_skill="mana_surge",skill_cooldown=0,inventory_count=0,selected_index=0,
  selected_item_name="",selected_rarity="common",inventory_text="Сумка",inventory_grid="",
  comparison_text="",hero_text="Герой",material_counts="",near_altar=false,near_secret=false,
  familiar_unlocked=false,target_boss=true,target_title="Хранитель · фаза 2/3",
  target_hp=286,target_max_hp=320,target_phase=2
},nil)
assert(self.boss_panel.enabled and self.boss_name.enabled and not self.target.enabled,"boss target must use the dedicated boss header")
assert(self.boss_phase.text=="ФАЗА 2" and self.boss_hp_fill.w>400,"boss phase and health ratio must be visible")
on_message(self,"boss_telegraph",{kind="spore_ring",duration=1},nil)
assert(self.boss_warning_bg.enabled and self.boss_warning.text:find("КОЛЬЦЕВАЯ ВОЛНА"),"boss telegraph must name the attack")
assert(self.boss_warning_bg.x+self.boss_warning_bg.w/2<=viewport_width/2,"portrait telegraph must stay left of the boss arena center")
assert(self.boss_warning_bg.y+self.boss_warning_bg.h/2<self.boss_panel.y-self.boss_panel.h/2,"portrait telegraph must stay below the boss header")
assert(self.boss_warning.text:find("Уйдите из зоны",1,true),"portrait telegraph must use a compact movement instruction")
update(self,1.1)
assert(not self.boss_warning_bg.enabled,"boss telegraph must clear after its warning window")
_G.require=original_require
print("OK: HUD portrait navigation, boss phase/health/telegraph, inventory, and touch controls")
