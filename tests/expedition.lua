local E=require("world.expedition")
local Spec=require("progression.specializations")
local B=require("combat.dungeon_boss")
local R=require("loot.dungeon_rewards")
local T={}
function T.run()
 local builds={{arcane_path=3,arcane_mastery=2},{survival_path=3,survival_instinct=2},{relic_path=3,relic_resonance=2},{summoner_path=3,familiar_pack=2}}
 local seen, wins={}, {0,0,0,0}
 for seed=1,1000 do
    local g=E.generate(seed*104729,seed%4+1)
    local again=E.generate(seed*104729,seed%4+1)
    assert(g.biome.id==again.biome.id and g.curse.id==again.curse.id)
    assert(g.rooms[g.altar].kind=="altar" and g.rooms[g.echo_altar].kind=="altar")
    seen[g.biome.id]=true
    local stats=E.boss_stats(g)
    assert(B.attack(B.new(g.depth,g.biome.attack),g.depth).kind==g.biome.attack)
    local claims={}
    local Session=require("world.dungeon_session")
    assert(Session.claim(claims,g.seed,g.depth,g.boss,"boss",{},40))
    assert(not Session.claim(claims,g.seed,g.depth,g.boss,"boss",{},40))
    local reward=E.scale_reward(R.boss(g.seed,g.depth),g)
    assert(reward.gold>=60+15*g.depth)
    for i,build in ipairs(builds) do
        local s=Spec.stats(build)
        local hp=100+s.max_hp
        local boss=B.new(g.depth,g.biome.attack); boss.hp=stats.hp; boss.max_hp=stats.hp
        local damage=math.floor((16+8*s.gear_multiplier)*s.damage_multiplier)
        local turn=0
        while hp>0 and boss.hp>0 and turn<100 do
            turn=turn+1
            B.damage(boss,damage+(s.summon_interval>0 and turn%3==0 and math.floor(damage*(0.35+s.summon_damage)) or 0))
            if boss.hp>0 and turn%4==0 then
                local a=B.attack(boss,g.depth)
                hp=hp-math.max(1,math.floor(a.damage*stats.damage)-s.defense)
            end
        end
        assert(turn<100)
        if boss.hp==0 then wins[i]=wins[i]+1 end
    end
 end
 assert(seen.crypt and seen.forge and seen.rift)
 assert(E.event("offer").hp_cost==15 and E.event("leave").reward==0)
 print("OK: 1000 экспедиций, 4000 расчётных боёв; победы "..table.concat(wins,"/"))
end
return T
