import subprocess,os
from PIL import Image,ImageDraw
V={"XOe":"XOe-lmXHPlg","eA":"eAgru3C8fmQ","uW":"uWBWME1ytbQ","thR":"thRunuHvUxg","Fm":"Fm8eDaX7LZE","HmZ":"HmZzZi564XA","QZ":"QZjQa3auUyo","7Q":"7Q4CjV6HoVA","H1":"H1PM8I7HNbA","OJ":"OJ_KdRyH7eo","atFt":"atFt0PjuWGs"}
G={"XOe":"SSX3","eA":"SSX2012","uW":"SSX2012","thR":"SSX2012","Fm":"SSXTricky","HmZ":"SSX3","QZ":"SSX1","7Q":"SSX3","H1":"SSXTricky","OJ":"SSX2012","atFt":"SSX2012"}
S={
"tracks":[("XOe",120,"peak1_cliff_arch"),("XOe",140,"peak1_kicker_over_trees"),("XOe",280,"peak1_wall_air_vista"),("XOe",320,"peak1_lodge_ramp"),("eA",10,"mteddie_tunnel_lights"),("eA",190,"mteddie_big_halfpipe"),("uW",60,"himalaya_cliff_ledge"),("uW",80,"himalaya_peak_heli"),("thR",24,"antarctica_wide_ice_arch"),("thR",44,"antarctica_ridge_peak"),("Fm",24,"canyon_launch_ramp"),("Fm",168,"big_vista_drop"),("Fm",276,"ice_cliff_air"),("HmZ",80,"purple_peak_line"),("QZ",14,"elysium_start_ramp")],
"air_tricks":[("7Q",6,"zoe_flip_inverted"),("7Q",21,"moby_superman_barspin"),("7Q",30,"psymon_guillotine"),("7Q",57,"viggo_inverted_lift"),("7Q",69,"elise_flip_over_ridge"),("7Q",84,"nate_board_release_tumble"),("7Q",99,"mac_air_long_grab"),("7Q",108,"allegra_capo_upside_down"),("7Q",123,"kaori_spin_5380"),("uW",55,"nose_grab_over_chasm"),("uW",75,"uber_spin_cliff"),("uW",90,"skyscraper_tweak_trees"),("thR",28,"backflip_over_ridge"),("Fm",276,"ice_cliff_grab")],
"hud":[("XOe",60,"tricky_spring_stars_combo"),("XOe",300,"combo_style_bonus_5820"),("H1",56,"big_air_bonus_trick_list"),("H1",160,"x3_multiplier_score"),("uW",90,"combo_list_massive"),("OJ",120,"huge_rocket_front_flip"),("OJ",160,"tricky_logo_meter_fill"),("OJ",220,"results_drop_bonus")],
"camera":[("eA",120,"low_chase_banking"),("eA",200,"wide_tunnel_lights"),("XOe",140,"high_pullback_kicker"),("XOe",180,"side_wide_halfpipe"),("uW",25,"fisheye_speed_tunnel"),("HmZ",120,"rail_low_trail"),("H1",104,"rear_cam_far_gap")],
"crash":[("atFt",169,"tumble_midair"),("atFt",181,"board_separates_x0"),("atFt",187,"ragdoll_on_slope_combo_lost"),("atFt",226,"results_rider_on_snow"),("7Q",84,"tumble_trail_scatter")],
"lobby_peak":[("HmZ",50,"start_gate_riders_lined"),("HmZ",30,"start_station_launch_lane"),("H1",8,"countdown_start_gate"),("OJ",70,"heli_drop_start"),("OJ",100,"start_slope_use_caution")],
}
out=[]
for th,L in S.items():
    d=f"{th}"; os.makedirs(d,exist_ok=True)
    tiles=[]
    for i,(k,t,w) in enumerate(L,1):
        fn=f"{d}/{i:02d}_{G[k]}_{w}.jpg"
        subprocess.run(["ffmpeg","-v","error","-y","-ss",str(t),"-i",f"_work/vid/{V[k]}.mp4","-frames:v","1","-q:v","2",fn])
        im=Image.open(fn).convert("RGB"); tiles.append((i,im.copy()))
        out.append((th,i,fn,V[k],t))
    w=384;cols=4
    ts=[]
    for i,im in tiles:
        h=int(im.height*w/im.width); im=im.resize((w,h)); ImageDraw.Draw(im).rectangle((0,0,22,14),fill=(0,0,0)); ImageDraw.Draw(im).text((3,2),f"{i:02d}",fill=(255,255,0)); ts.append(im)
    h=max(x.height for x in ts); rows=(len(ts)+cols-1)//cols
    Sh=Image.new("RGB",(cols*w,rows*h))
    for j,im in enumerate(ts): Sh.paste(im,((j%cols)*w,(j//cols)*h))
    Sh.save(f"{th}/sheet.jpg",quality=85)
for o in out: print(*o)
