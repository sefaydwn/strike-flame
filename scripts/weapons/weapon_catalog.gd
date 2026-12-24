extends RefCounted
class_name WeaponCatalog

# CS2-inspired weapon roster. Prices and combat values are tuned for Strike Flame.
const WEAPONS := {
	"glock_18": {"name":"Glock-18","category":"TABANCA","slot":"secondary","price":200,"mag":20,"reserve":120,"rate":0.16,"damage":20,"reload":2.2,"range":105.0,"recoil":2.4},
	"usp_s": {"name":"USP-S","category":"TABANCA","slot":"secondary","price":200,"mag":12,"reserve":24,"rate":0.19,"damage":31,"reload":2.2,"range":130.0,"recoil":2.0},
	"p2000": {"name":"P2000","category":"TABANCA","slot":"secondary","price":200,"mag":13,"reserve":52,"rate":0.18,"damage":28,"reload":2.2,"range":115.0,"recoil":2.1},
	"dual_berettas": {"name":"Dual Berettas","category":"TABANCA","slot":"secondary","price":300,"mag":30,"reserve":120,"rate":0.12,"damage":18,"reload":3.8,"range":90.0,"recoil":3.0},
	"p250": {"name":"P250","category":"TABANCA","slot":"secondary","price":300,"mag":13,"reserve":26,"rate":0.16,"damage":32,"reload":2.2,"range":120.0,"recoil":2.4},
	"five_seven": {"name":"Five-SeveN","category":"TABANCA","slot":"secondary","price":500,"mag":20,"reserve":100,"rate":0.16,"damage":27,"reload":2.2,"range":125.0,"recoil":2.2},
	"tec9": {"name":"Tec-9","category":"TABANCA","slot":"secondary","price":500,"mag":18,"reserve":90,"rate":0.13,"damage":24,"reload":2.5,"range":100.0,"recoil":3.2},
	"cz75": {"name":"CZ75-Auto","category":"TABANCA","slot":"secondary","price":500,"mag":12,"reserve":12,"rate":0.09,"damage":22,"reload":2.7,"range":90.0,"recoil":3.5},
	"desert_eagle": {"name":"Desert Eagle","category":"TABANCA","slot":"secondary","price":700,"mag":7,"reserve":35,"rate":0.32,"damage":53,"reload":2.2,"range":180.0,"recoil":5.0},
	"r8_revolver": {"name":"R8 Revolver","category":"TABANCA","slot":"secondary","price":600,"mag":8,"reserve":8,"rate":0.38,"damage":55,"reload":2.3,"range":170.0,"recoil":5.5},
	"mac10": {"name":"MAC-10","category":"HAFİF MAKİNELİ","slot":"primary","price":1050,"mag":30,"reserve":100,"rate":0.075,"damage":22,"reload":2.6,"range":95.0,"recoil":3.6},
	"mp9": {"name":"MP9","category":"HAFİF MAKİNELİ","slot":"primary","price":1250,"mag":30,"reserve":120,"rate":0.07,"damage":24,"reload":2.1,"range":105.0,"recoil":3.1},
	"mp7": {"name":"MP7","category":"HAFİF MAKİNELİ","slot":"primary","price":1500,"mag":30,"reserve":120,"rate":0.085,"damage":25,"reload":3.1,"range":125.0,"recoil":2.8},
	"mp5_sd": {"name":"MP5-SD","category":"HAFİF MAKİNELİ","slot":"primary","price":1500,"mag":30,"reserve":120,"rate":0.085,"damage":24,"reload":2.9,"range":120.0,"recoil":2.7},
	"ump45": {"name":"UMP-45","category":"HAFİF MAKİNELİ","slot":"primary","price":1200,"mag":25,"reserve":100,"rate":0.105,"damage":30,"reload":3.5,"range":120.0,"recoil":3.0},
	"p90": {"name":"P90","category":"HAFİF MAKİNELİ","slot":"primary","price":2350,"mag":50,"reserve":100,"rate":0.067,"damage":22,"reload":3.3,"range":110.0,"recoil":2.8},
	"pp_bizon": {"name":"PP-Bizon","category":"HAFİF MAKİNELİ","slot":"primary","price":1400,"mag":64,"reserve":120,"rate":0.08,"damage":21,"reload":2.4,"range":105.0,"recoil":2.6},
	"nova": {"name":"Nova","category":"POMPALI","slot":"primary","price":1050,"mag":8,"reserve":32,"rate":0.9,"damage":80,"reload":3.0,"range":38.0,"recoil":7.0},
	"xm1014": {"name":"XM1014","category":"POMPALI","slot":"primary","price":2000,"mag":7,"reserve":32,"rate":0.22,"damage":75,"reload":3.0,"range":42.0,"recoil":6.0},
	"mag7": {"name":"MAG-7","category":"POMPALI","slot":"primary","price":1300,"mag":5,"reserve":32,"rate":0.85,"damage":88,"reload":2.4,"range":35.0,"recoil":7.0},
	"sawed_off": {"name":"Sawed-Off","category":"POMPALI","slot":"primary","price":1100,"mag":7,"reserve":32,"rate":0.9,"damage":85,"reload":3.0,"range":32.0,"recoil":7.5},
	"famas": {"name":"FAMAS","category":"TÜFEK","slot":"primary","price":2050,"mag":25,"reserve":90,"rate":0.085,"damage":30,"reload":3.3,"range":175.0,"recoil":2.9},
	"galil_ar": {"name":"Galil AR","category":"TÜFEK","slot":"primary","price":1800,"mag":35,"reserve":90,"rate":0.09,"damage":30,"reload":2.8,"range":175.0,"recoil":3.1},
	"ak47": {"name":"AK-47","category":"TÜFEK","slot":"primary","price":2700,"mag":30,"reserve":90,"rate":0.10,"damage":36,"reload":2.5,"range":210.0,"recoil":3.8},
	"m4a4": {"name":"M4A4","category":"TÜFEK","slot":"primary","price":3000,"mag":30,"reserve":90,"rate":0.09,"damage":33,"reload":3.1,"range":200.0,"recoil":2.9},
	"m4a1_s": {"name":"M4A1-S","category":"TÜFEK","slot":"primary","price":2900,"mag":20,"reserve":80,"rate":0.095,"damage":34,"reload":3.1,"range":205.0,"recoil":2.6},
	"aug": {"name":"AUG","category":"TÜFEK","slot":"primary","price":3300,"mag":30,"reserve":90,"rate":0.09,"damage":31,"reload":3.8,"range":220.0,"recoil":2.5},
	"sg553": {"name":"SG 553","category":"TÜFEK","slot":"primary","price":3000,"mag":30,"reserve":90,"rate":0.09,"damage":30,"reload":2.8,"range":220.0,"recoil":2.8},
	"ssg08": {"name":"SSG 08","category":"KESKİN NİŞANCI","slot":"primary","price":1700,"mag":10,"reserve":90,"rate":1.25,"damage":88,"reload":3.7,"range":300.0,"recoil":6.0},
	"awp": {"name":"AWP","category":"KESKİN NİŞANCI","slot":"primary","price":4750,"mag":5,"reserve":30,"rate":1.45,"damage":115,"reload":3.7,"range":400.0,"recoil":7.0},
	"scar20": {"name":"SCAR-20","category":"KESKİN NİŞANCI","slot":"primary","price":5000,"mag":20,"reserve":90,"rate":0.25,"damage":80,"reload":3.1,"range":300.0,"recoil":4.0},
	"g3sg1": {"name":"G3SG1","category":"KESKİN NİŞANCI","slot":"primary","price":5000,"mag":20,"reserve":90,"rate":0.25,"damage":80,"reload":3.1,"range":300.0,"recoil":4.0},
	"m249": {"name":"M249","category":"AĞIR SİLAH","slot":"primary","price":5200,"mag":100,"reserve":200,"rate":0.075,"damage":32,"reload":5.7,"range":190.0,"recoil":4.2},
	"negev": {"name":"Negev","category":"AĞIR SİLAH","slot":"primary","price":1700,"mag":150,"reserve":300,"rate":0.065,"damage":25,"reload":5.7,"range":160.0,"recoil":4.8},
	"zeus": {"name":"Zeus x27","category":"EKİPMAN","slot":"gear","price":200},
	"kevlar": {"name":"Kevlar Yelek","category":"EKİPMAN","slot":"gear","price":650},
	"vesthelm": {"name":"Yelek + Kask","category":"EKİPMAN","slot":"gear","price":1000},
	"defusekit": {"name":"İmha Kiti","category":"EKİPMAN","slot":"gear","price":400},
	"flashbang": {"name":"Flaş Bombası","category":"EKİPMAN","slot":"gear","price":200},
	"smoke_grenade": {"name":"Sis Bombası","category":"EKİPMAN","slot":"gear","price":300},
	"he_grenade": {"name":"El Bombası","category":"EKİPMAN","slot":"gear","price":300},
	"molotov": {"name":"Molotof / Yanıcı","category":"EKİPMAN","slot":"gear","price":400},
	"decoy": {"name":"Sahte Bomba","category":"EKİPMAN","slot":"gear","price":50}
}

const ACCURACY_PROFILES := {
	"TABANCA": {"base":0.13, "move":0.95, "air":1.55, "shot":0.38, "max":1.15, "recovery":1.85},
	"HAFİF MAKİNELİ": {"base":0.20, "move":1.30, "air":1.75, "shot":0.22, "max":1.60, "recovery":1.80},
	"POMPALI": {"base":0.42, "move":1.15, "air":1.65, "shot":0.10, "max":0.90, "recovery":2.40},
	"TÜFEK": {"base":0.11, "move":1.05, "air":1.85, "shot":0.28, "max":1.55, "recovery":1.65},
	"KESKİN NİŞANCI": {"base":0.055, "move":0.78, "air":2.10, "shot":0.30, "max":1.70, "recovery":1.25},
	"AĞIR SİLAH": {"base":0.19, "move":1.30, "air":2.0, "shot":0.21, "max":2.00, "recovery":1.50}
}


static func get_weapon(weapon_id: String) -> Dictionary:
	return WEAPONS.get(weapon_id, {}).duplicate(true)


static func get_accuracy_profile(weapon_id: String) -> Dictionary:
	var weapon: Dictionary = WEAPONS.get(weapon_id, {})
	var category := str(weapon.get("category", "TÜFEK"))
	var profile: Dictionary = ACCURACY_PROFILES.get(category, ACCURACY_PROFILES["TÜFEK"])
	return profile.duplicate(true)

static func get_categories() -> Array[String]:
	return ["TABANCA", "HAFİF MAKİNELİ", "POMPALI", "TÜFEK", "KESKİN NİŞANCI", "AĞIR SİLAH", "EKİPMAN"]
