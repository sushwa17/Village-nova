"""
VillageNova Comprehensive Andhra Pradesh Rural Geographic Directory & Live Geocoder.

Covers ALL 26 Districts of Andhra Pradesh with ~185 major mandals/villages,
verified WGS84 GPS coordinates, predominant soil types, major crops, and APMC mandis,
PLUS live Open-Meteo Geocoding fallback so literally ANY of Andhra Pradesh's 17,000+
revenue villages and hamlets can be searched, selected, and paired with live weather.
"""

from __future__ import annotations

import logging
import os
import sys
import uuid
from typing import Any, Dict, List, Optional, Tuple

import httpx

logger = logging.getLogger(__name__)

_AP_UUID_NAMESPACE = uuid.UUID("a1b2c3d4-e5f6-4a7b-8c9d-0e1f2a3b4c5d")
OPEN_METEO_GEOCODE_URL = "https://geocoding-api.open-meteo.com/v1/search"


def _ap_village_uuid(district: str, name: str) -> uuid.UUID:
    return uuid.uuid5(_AP_UUID_NAMESPACE, f"ap:{district.strip().lower()}:{name.strip().lower()}")


# All 26 Official Districts of Andhra Pradesh -> (soil_type, major_crops, primary_mandi, villages[(name, mandal, lat, lon, pincode)])
AP_DISTRICTS_CATALOG: Dict[str, Dict[str, Any]] = {
    "Alluri Sitharama Raju": {
        "soil_type": "Red Laterite & Forest Loam",
        "major_crops": ["Coffee", "Pepper", "Paddy", "Turmeric", "Ginger"],
        "apmc_mandi": "Paderu AMC",
        "villages": [
            ("Paderu", "Paderu", 18.0833, 82.6667, "531024"),
            ("Araku Valley", "Araku Valley", 18.3273, 82.8775, "531149"),
            ("Ananthagiri", "Ananthagiri", 18.2276, 83.0218, "535145"),
            ("Chintapalli", "Chintapalli", 17.8716, 82.3547, "531111"),
            ("Rampachodavaram", "Rampachodavaram", 17.4417, 81.7770, "533288"),
            ("Maredumilli", "Maredumilli", 17.6005, 81.7124, "533295"),
            ("G. Madugula", "G. Madugula", 18.0190, 82.5210, "531029"),
        ],
    },
    "Anakapalli": {
        "soil_type": "Red Loamy & Coastal Alluvial",
        "major_crops": ["Sugarcane", "Paddy", "Coconut", "Cashew", "Banana"],
        "apmc_mandi": "Anakapalli Jaggery & AMC",
        "villages": [
            ("Anakapalli", "Anakapalli", 17.6913, 83.0039, "531001"),
            ("Narsipatnam", "Narsipatnam", 17.6673, 82.6126, "531116"),
            ("Yelamanchili", "Yelamanchili", 17.5494, 82.8588, "531055"),
            ("Chodavaram", "Chodavaram", 17.8286, 82.9378, "531036"),
            ("Kasimkota", "Kasimkota", 17.6581, 82.9718, "531031"),
            ("Payakaraopeta", "Payakaraopeta", 17.3627, 82.5673, "531126"),
            ("Nakkapalli", "Nakkapalli", 17.4193, 82.7166, "531081"),
        ],
    },
    "Anantapur": {
        "soil_type": "Red Sandy Loam & Black Cotton",
        "major_crops": ["Groundnut", "Cotton", "Banana", "Sweet Orange", "Red Gram"],
        "apmc_mandi": "Anantapur AMC",
        "villages": [
            ("Anantapur", "Anantapur", 14.6819, 77.6006, "515001"),
            ("Guntakal", "Guntakal", 15.1670, 77.3769, "515801"),
            ("Tadipatri", "Tadipatri", 14.9091, 78.0092, "515411"),
            ("Rayadurg", "Rayadurg", 14.6961, 76.8548, "515865"),
            ("Kalyandurg", "Kalyandurg", 14.5504, 77.1072, "515761"),
            ("Uravakonda", "Uravakonda", 14.9463, 77.2591, "515812"),
            ("Gooty", "Gooty", 15.1180, 77.6384, "515401"),
            ("Singanamala", "Singanamala", 14.8012, 77.7191, "515435"),
        ],
    },
    "Annamayya": {
        "soil_type": "Red Sandy & Gravelly Loam",
        "major_crops": ["Tomato", "Mango", "Groundnut", "Papaya", "Mulberry"],
        "apmc_mandi": "Madanapalle Tomato Market",
        "villages": [
            ("Rayachoti", "Rayachoti", 14.0580, 78.7510, "516269"),
            ("Madanapalle", "Madanapalle", 13.5503, 78.5029, "517325"),
            ("Rajampet", "Rajampet", 14.1954, 79.1584, "516115"),
            ("Pileru", "Pileru", 13.6552, 78.9438, "517214"),
            ("Railway Kodur", "Kodur", 13.9562, 79.3497, "516101"),
            ("Tamballapalle", "Tamballapalle", 13.7966, 78.4264, "517418"),
            ("Kalikiri", "Kalikiri", 13.6429, 78.7988, "517234"),
        ],
    },
    "Bapatla": {
        "soil_type": "Coastal Alluvial & Deltaic Black",
        "major_crops": ["Paddy", "Chilli", "Black Gram", "Cotton", "Aquaculture"],
        "apmc_mandi": "Bapatla & Chirala AMC",
        "villages": [
            ("Bapatla", "Bapatla", 15.9044, 80.4675, "522101"),
            ("Chirala", "Chirala", 15.8246, 80.3521, "523155"),
            ("Repalle", "Repalle", 16.0185, 80.8295, "522265"),
            ("Addanki", "Addanki", 15.8112, 79.9735, "523201"),
            ("Parchur", "Parchur", 15.9682, 80.2683, "523169"),
            ("Martur", "Martur", 15.9953, 80.0681, "523301"),
            ("Vemuru", "Vemuru", 16.1782, 80.7372, "522261"),
            ("Nizampatnam", "Nizampatnam", 15.9073, 80.6698, "522314"),
        ],
    },
    "Chittoor": {
        "soil_type": "Red Loamy & Sandy Clay",
        "major_crops": ["Mango", "Tomato", "Sugarcane", "Groundnut", "Dairy"],
        "apmc_mandi": "Chittoor & Palamaner AMC",
        "villages": [
            ("Chittoor", "Chittoor", 13.2172, 79.1003, "517001"),
            ("Palamaner", "Palamaner", 13.2000, 78.7500, "517408"),
            ("Kuppam", "Kuppam", 12.7484, 78.3422, "517425"),
            ("Punganur", "Punganur", 13.3667, 78.5833, "517247"),
            ("Nagari", "Nagari", 13.3210, 79.5855, "517590"),
            ("Gangadhara Nellore", "GD Nellore", 13.2294, 79.2178, "517125"),
            ("Bangarupalem", "Bangarupalem", 13.1950, 78.9022, "517416"),
        ],
    },
    "Dr. B.R. Ambedkar Konaseema": {
        "soil_type": "Godavari Deltaic Alluvial",
        "major_crops": ["Paddy", "Coconut", "Banana", "Oil Palm", "Aquaculture"],
        "apmc_mandi": "Ravulapalem & Amalapuram AMC",
        "villages": [
            ("Amalapuram", "Amalapuram", 16.5787, 82.0061, "533201"),
            ("Ravulapalem", "Ravulapalem", 16.7623, 81.8384, "533238"),
            ("Ramachandrapuram", "Ramachandrapuram", 16.8364, 82.0273, "533255"),
            ("Mandapeta", "Mandapeta", 16.8667, 81.9333, "533308"),
            ("Razole", "Razole", 16.4730, 81.8390, "533242"),
            ("Mummidivaram", "Mummidivaram", 16.6458, 82.1112, "533216"),
            ("Kothapeta", "Kothapeta", 16.7160, 81.8946, "533223"),
        ],
    },
    "East Godavari": {
        "soil_type": "Alluvial & Red Loamy",
        "major_crops": ["Paddy", "Sugarcane", "Oil Palm", "Banana", "Tobacco"],
        "apmc_mandi": "Rajamahendravaram AMC",
        "villages": [
            ("Rajamahendravaram", "Rajahmundry", 17.0005, 81.8040, "533101"),
            ("Kovvur", "Kovvur", 17.0156, 81.7277, "534350"),
            ("Nidadavole", "Nidadavole", 16.9061, 81.6713, "534301"),
            ("Rajanagaram", "Rajanagaram", 17.0789, 81.8975, "533294"),
            ("Korukonda", "Korukonda", 17.1639, 81.8257, "533289"),
            ("Gokavaram", "Gokavaram", 17.2571, 81.8498, "533286"),
            ("Anaparthi", "Anaparthi", 16.9325, 81.9585, "533342"),
        ],
    },
    "Eluru": {
        "soil_type": "Deltaic Alluvial & Red Loam",
        "major_crops": ["Paddy", "Oil Palm", "Cocoa", "Mango", "Aquaculture"],
        "apmc_mandi": "Eluru & Nuzvid AMC",
        "villages": [
            ("Eluru", "Eluru", 16.7107, 81.0952, "534001"),
            ("Jangareddygudem", "Jangareddygudem", 17.1225, 81.2923, "534447"),
            ("Nuzvid", "Nuzvid", 16.7880, 80.8465, "521201"),
            ("Chintalapudi", "Chintalapudi", 17.0667, 80.9833, "534460"),
            ("Kaikaluru", "Kaikaluru", 16.5517, 81.2131, "521333"),
            ("Denduluru", "Denduluru", 16.7590, 81.1695, "534432"),
            ("Polavaram", "Polavaram", 17.2477, 81.6432, "534315"),
        ],
    },
    "Guntur": {
        "soil_type": "Deep Black Cotton & Alluvial",
        "major_crops": ["Chilli", "Cotton", "Paddy", "Turmeric", "Black Gram"],
        "apmc_mandi": "Guntur Mirchi Yard (Asia's Largest)",
        "villages": [
            ("Guntur", "Guntur", 16.3067, 80.4365, "522001"),
            ("Tenali", "Tenali", 16.2428, 80.6400, "522201"),
            ("Mangalagiri", "Mangalagiri", 16.4307, 80.5687, "522503"),
            ("Ponnur", "Ponnur", 16.0667, 80.5500, "522124"),
            ("Tadikonda", "Tadikonda", 16.4167, 80.4500, "522236"),
            ("Prathipadu", "Prathipadu", 16.1753, 80.3358, "522019"),
            ("Tadepalle", "Tadepalle", 16.4667, 80.6000, "522501"),
            ("Chebrolu", "Chebrolu", 16.2000, 80.5200, "522212"),
            ("Lam", "Tadikonda", 16.3640, 80.4310, "522034"),
        ],
    },
    "Kakinada": {
        "soil_type": "Coastal Alluvial & Red Loamy",
        "major_crops": ["Paddy", "Coconut", "Cashew", "Cotton", "Aquaculture"],
        "apmc_mandi": "Kakinada & Tuni AMC",
        "villages": [
            ("Kakinada", "Kakinada", 16.9891, 82.2475, "533001"),
            ("Peddapuram", "Peddapuram", 17.0772, 82.1378, "533437"),
            ("Pithapuram", "Pithapuram", 17.1167, 82.2667, "533450"),
            ("Samalkota", "Samalkota", 17.0531, 82.1695, "533440"),
            ("Tuni", "Tuni", 17.3574, 82.5443, "533401"),
            ("Jaggampeta", "Jaggampeta", 17.1764, 82.0628, "533435"),
            ("Tallarevu", "Tallarevu", 16.8260, 82.2121, "533463"),
        ],
    },
    "Krishna": {
        "soil_type": "Krishna Deltaic Black & Alluvial",
        "major_crops": ["Paddy", "Black Gram", "Sugarcane", "Turmeric", "Aquaculture"],
        "apmc_mandi": "Gudivada & Machilipatnam AMC",
        "villages": [
            ("Machilipatnam", "Machilipatnam", 16.1875, 81.1389, "521001"),
            ("Gudivada", "Gudivada", 16.4350, 80.9926, "521301"),
            ("Avanigadda", "Avanigadda", 16.0215, 80.9182, "521121"),
            ("Vuyyuru", "Vuyyuru", 16.3652, 80.8442, "521165"),
            ("Gannavaram", "Gannavaram", 16.5416, 80.8050, "521101"),
            ("Pamarru", "Pamarru", 16.3264, 80.9636, "521157"),
            ("Pedana", "Pedana", 16.2564, 81.1422, "521366"),
            ("Movva", "Movva", 16.2156, 80.9277, "521135"),
        ],
    },
    "Kurnool": {
        "soil_type": "Medium to Deep Black Cotton",
        "major_crops": ["Cotton", "Onion", "Groundnut", "Chilli", "Red Gram"],
        "apmc_mandi": "Kurnool & Adoni AMC",
        "villages": [
            ("Kurnool", "Kurnool", 15.8281, 78.0373, "518001"),
            ("Adoni", "Adoni", 15.6279, 77.2750, "518301"),
            ("Yemmiganur", "Yemmiganur", 15.7689, 77.4820, "518360"),
            ("Pattikonda", "Pattikonda", 15.3982, 77.5096, "518380"),
            ("Alur", "Alur", 15.3941, 77.2248, "518395"),
            ("Mantralayam", "Mantralayam", 15.9457, 77.4257, "518345"),
            ("Kodumur", "Kodumur", 15.6894, 77.7755, "518464"),
            ("Orvakal", "Orvakal", 15.6870, 78.1650, "518010"),
        ],
    },
    "Nandyal": {
        "soil_type": "Black Cotton & Calcareous Soil",
        "major_crops": ["Paddy", "Bengal Gram", "Cotton", "Banana", "Turmeric"],
        "apmc_mandi": "Nandyal AMC",
        "villages": [
            ("Nandyal", "Nandyal", 15.4777, 78.4873, "518501"),
            ("Dhone", "Dhone", 15.3945, 77.8712, "518222"),
            ("Allagadda", "Allagadda", 15.1319, 78.5105, "518543"),
            ("Atmakur", "Atmakur", 15.8794, 78.5877, "518422"),
            ("Banaganapalle", "Banaganapalle", 15.3183, 78.2275, "518124"),
            ("Nandikotkur", "Nandikotkur", 15.8548, 78.2660, "518401"),
            ("Koilkuntla", "Koilkuntla", 15.2367, 78.3168, "518134"),
            ("Srisailam", "Srisailam", 16.0733, 78.8687, "518101"),
        ],
    },
    "NTR": {
        "soil_type": "Black Cotton & Red Loamy",
        "major_crops": ["Paddy", "Cotton", "Chilli", "Mango", "Subabul"],
        "apmc_mandi": "Vijayawada & Nandigama AMC",
        "villages": [
            ("Vijayawada", "Vijayawada", 16.5062, 80.6480, "520001"),
            ("Nandigama", "Nandigama", 16.7745, 80.2856, "521185"),
            ("Jaggaiahpeta", "Jaggaiahpeta", 16.8920, 80.0976, "521175"),
            ("Tiruvuru", "Tiruvuru", 17.1100, 80.6100, "521235"),
            ("Mylavaram", "Mylavaram", 16.7621, 80.6426, "521230"),
            ("Ibrahimpatnam", "Ibrahimpatnam", 16.5913, 80.5256, "521456"),
            ("Kanchikacherla", "Kanchikacherla", 16.6852, 80.3910, "521180"),
        ],
    },
    "Palnadu": {
        "soil_type": "Black Cotton & Red Chalkas",
        "major_crops": ["Chilli", "Cotton", "Paddy", "Red Gram", "Maize"],
        "apmc_mandi": "Narasaraopet & Piduguralla AMC",
        "villages": [
            ("Narasaraopet", "Narasaraopet", 16.2349, 80.0490, "522601"),
            ("Chilakaluripet", "Chilakaluripet", 16.0892, 80.1672, "522616"),
            ("Sattenapalle", "Sattenapalle", 16.3962, 80.1514, "522403"),
            ("Piduguralla", "Piduguralla", 16.4773, 79.8886, "522413"),
            ("Vinukonda", "Vinukonda", 16.0537, 79.7407, "522647"),
            ("Macherla", "Macherla", 16.4760, 79.4394, "522426"),
            ("Amaravathi", "Amaravathi", 16.5730, 80.3575, "522020"),
            ("Gurazala", "Gurazala", 16.5546, 79.6391, "522415"),
        ],
    },
    "Parvathipuram Manyam": {
        "soil_type": "Red Loamy & Hilly Forest Soil",
        "major_crops": ["Paddy", "Cotton", "Cashew", "Banana", "Turmeric"],
        "apmc_mandi": "Parvathipuram AMC",
        "villages": [
            ("Parvathipuram", "Parvathipuram", 18.7833, 83.4255, "535501"),
            ("Salur", "Salur", 18.5167, 83.2000, "535591"),
            ("Palakonda", "Palakonda", 18.6000, 83.7500, "532440"),
            ("Kurupam", "Kurupam", 18.8673, 83.5539, "535524"),
            ("Seethampeta", "Seethampeta", 18.6789, 83.8294, "532443"),
            ("Veeraghattam", "Veeraghattam", 18.6881, 83.6213, "532460"),
        ],
    },
    "Prakasam": {
        "soil_type": "Black Cotton & Red Sandy",
        "major_crops": ["Tobacco", "Bengal Gram", "Chilli", "Cotton", "Subabul"],
        "apmc_mandi": "Ongole & Markapur AMC",
        "villages": [
            ("Ongole", "Ongole", 15.5057, 80.0499, "523001"),
            ("Markapur", "Markapur", 15.7350, 79.2700, "523316"),
            ("Kanigiri", "Kanigiri", 15.4050, 79.5120, "523230"),
            ("Giddalur", "Giddalur", 15.3775, 78.9267, "523357"),
            ("Podili", "Podili", 15.6052, 79.6164, "523240"),
            ("Darsi", "Darsi", 15.7720, 79.6805, "523247"),
            ("Chimakurthy", "Chimakurthy", 15.5877, 79.8698, "523226"),
        ],
    },
    "Sri Potti Sriramulu Nellore": {
        "soil_type": "Coastal Alluvial & Red Sandy",
        "major_crops": ["Paddy", "Acid Lime", "Aquaculture", "Black Gram", "Cotton"],
        "apmc_mandi": "Nellore & Kavali AMC",
        "villages": [
            ("Nellore", "Nellore", 14.4426, 79.9865, "524001"),
            ("Kavali", "Kavali", 14.9132, 79.9930, "524201"),
            ("Kandukur", "Kandukur", 15.2156, 79.9038, "523105"),
            ("Atmakur", "Atmakur", 14.6184, 79.6226, "524322"),
            ("Kovur", "Kovur", 14.5020, 79.9855, "524137"),
            ("Buchireddypalem", "Buchireddypalem", 14.5403, 79.8780, "524305"),
            ("Allur", "Allur", 14.6852, 80.0566, "524315"),
            ("Udayagiri", "Udayagiri", 14.8722, 79.3075, "524226"),
        ],
    },
    "Sri Sathya Sai": {
        "soil_type": "Red Sandy Loam",
        "major_crops": ["Groundnut", "Mulberry", "Maize", "Pomegranate", "Tomato"],
        "apmc_mandi": "Hindupur & Kadiri AMC",
        "villages": [
            ("Puttaparthi", "Puttaparthi", 14.1652, 77.8117, "515134"),
            ("Hindupur", "Hindupur", 13.8281, 77.4914, "515201"),
            ("Dharmavaram", "Dharmavaram", 14.4142, 77.7206, "515671"),
            ("Kadiri", "Kadiri", 14.1128, 78.1618, "515591"),
            ("Penukonda", "Penukonda", 14.0833, 77.5933, "515110"),
            ("Madakasira", "Madakasira", 13.9410, 77.2742, "515301"),
            ("Bukkapatnam", "Bukkapatnam", 14.1977, 77.8017, "515144"),
        ],
    },
    "Srikakulam": {
        "soil_type": "Coastal Sandy & Red Loam",
        "major_crops": ["Paddy", "Cashew", "Coconut", "Black Gram", "Maize"],
        "apmc_mandi": "Srikakulam & Palasa Cashew AMC",
        "villages": [
            ("Srikakulam", "Srikakulam", 18.2949, 83.8938, "532001"),
            ("Amadalavalasa", "Amadalavalasa", 18.4144, 83.9022, "532185"),
            ("Tekkali", "Tekkali", 18.6059, 84.2348, "532201"),
            ("Palasa", "Palasa", 18.7726, 84.4101, "532221"),
            ("Ichchapuram", "Ichchapuram", 19.1135, 84.6869, "532312"),
            ("Narasannapeta", "Narasannapeta", 18.4167, 84.0450, "532421"),
            ("Etcherla", "Etcherla", 18.2856, 83.8226, "532410"),
        ],
    },
    "Tirupati": {
        "soil_type": "Red Loamy & Coastal Sandy",
        "major_crops": ["Paddy", "Groundnut", "Mango", "Sugarcane", "Acid Lime"],
        "apmc_mandi": "Tirupati & Gudur Lemon AMC",
        "villages": [
            ("Tirupati", "Tirupati", 13.6288, 79.4192, "517501"),
            ("Srikalahasti", "Srikalahasti", 13.7498, 79.6984, "517644"),
            ("Gudur", "Gudur", 14.1487, 79.8504, "524101"),
            ("Chandragiri", "Chandragiri", 13.5836, 79.3186, "517101"),
            ("Sullurpeta", "Sullurpeta", 13.7010, 80.0205, "524121"),
            ("Naidupeta", "Naidupeta", 13.9052, 79.8938, "524126"),
            ("Venkatagiri", "Venkatagiri", 13.9614, 79.5833, "524132"),
            ("Puttur", "Puttur", 13.4419, 79.5531, "517583"),
            ("Renigunta", "Renigunta", 13.6500, 79.5167, "517520"),
        ],
    },
    "Visakhapatnam": {
        "soil_type": "Coastal Red Loam",
        "major_crops": ["Paddy", "Vegetables", "Coconut", "Cashew", "Floriculture"],
        "apmc_mandi": "Visakhapatnam Rythu Bazaar",
        "villages": [
            ("Visakhapatnam", "Visakhapatnam", 17.6868, 83.2185, "530001"),
            ("Bheemunipatnam", "Bheemunipatnam", 17.8901, 83.4525, "531163"),
            ("Pendurthi", "Pendurthi", 17.8012, 83.2041, "531173"),
            ("Anandapuram", "Anandapuram", 17.9050, 83.3680, "530052"),
            ("Padmanabham", "Padmanabham", 17.9885, 83.3388, "531219"),
            ("Gajuwaka", "Gajuwaka", 17.6905, 83.2093, "530026"),
        ],
    },
    "Vizianagaram": {
        "soil_type": "Red Sandy Loam",
        "major_crops": ["Paddy", "Maize", "Mango", "Mesta", "Sugarcane"],
        "apmc_mandi": "Vizianagaram & Bobbili AMC",
        "villages": [
            ("Vizianagaram", "Vizianagaram", 18.1067, 83.3956, "535001"),
            ("Bobbili", "Bobbili", 18.5732, 83.3600, "535558"),
            ("Rajam", "Rajam", 18.4488, 83.6615, "532127"),
            ("Cheepurupalli", "Cheepurupalli", 18.3081, 83.5705, "535128"),
            ("Gajapathinagaram", "Gajapathinagaram", 18.2827, 83.3365, "535270"),
            ("Nellimarla", "Nellimarla", 18.1656, 83.4381, "535217"),
            ("Srungavarapukota", "S. Kota", 18.1135, 83.1404, "535145"),
            ("Kothavalasa", "Kothavalasa", 17.8935, 83.1869, "535183"),
        ],
    },
    "West Godavari": {
        "soil_type": "Godavari Deltaic Alluvial",
        "major_crops": ["Paddy", "Aquaculture", "Coconut", "Banana", "Sugarcane"],
        "apmc_mandi": "Tadepalligudem & Bhimavaram AMC",
        "villages": [
            ("Bhimavaram", "Bhimavaram", 16.5449, 81.5212, "534201"),
            ("Tadepalligudem", "Tadepalligudem", 16.8147, 81.5272, "534101"),
            ("Tanuku", "Tanuku", 16.7567, 81.6815, "534211"),
            ("Narasapuram", "Narasapuram", 16.4330, 81.6966, "534275"),
            ("Palakollu", "Palakollu", 16.5174, 81.7253, "534260"),
            ("Akividu", "Akividu", 16.5821, 81.3788, "534235"),
            ("Attili", "Attili", 16.6939, 81.6006, "534134"),
            ("Undi", "Undi", 16.5861, 81.4614, "534199"),
        ],
    },
    "YSR Kadapa": {
        "soil_type": "Red Loamy & Black Clay",
        "major_crops": ["Banana", "Turmeric", "Bengal Gram", "Sweet Orange", "Paddy"],
        "apmc_mandi": "Kadapa & Proddatur AMC",
        "villages": [
            ("Kadapa", "Kadapa", 14.4673, 78.8242, "516001"),
            ("Proddatur", "Proddatur", 14.7502, 78.5481, "516360"),
            ("Pulivendula", "Pulivendula", 14.4220, 78.2271, "516390"),
            ("Jammalamadugu", "Jammalamadugu", 14.8465, 78.3822, "516434"),
            ("Badvel", "Badvel", 14.7429, 79.0642, "516227"),
            ("Mydukur", "Mydukur", 14.7256, 78.7327, "516172"),
            ("Kamalapuram", "Kamalapuram", 14.5988, 78.6657, "516289"),
            ("Sidhout", "Sidhout", 14.4701, 78.9690, "516237"),
        ],
    },
}

# Build flat lookup indexes on module import
AP_VILLAGES_LIST: List[Dict[str, Any]] = []
_BY_ID: Dict[str, Dict[str, Any]] = {}
_BY_NAME_KEY: Dict[str, Dict[str, Any]] = {}
_DYNAMIC_GEOCODED_CACHE: Dict[str, Dict[str, Any]] = {}


def _init_catalog() -> None:
    for district_name, meta in AP_DISTRICTS_CATALOG.items():
        for v_name, mandal, lat, lon, pincode in meta["villages"]:
            vid = _ap_village_uuid(district_name, v_name)
            entry = {
                "id": vid,
                "name": v_name,
                "mandal": mandal,
                "district": district_name,
                "state": "Andhra Pradesh",
                "pincode": pincode,
                "latitude": lat,
                "longitude": lon,
                "soil_type": meta["soil_type"],
                "major_crops": list(meta["major_crops"]),
                "apmc_mandi": meta["apmc_mandi"],
            }
            AP_VILLAGES_LIST.append(entry)
            _BY_ID[str(vid)] = entry
            _BY_NAME_KEY[f"{v_name.lower()}|{district_name.lower()}"] = entry
            if v_name.lower() not in _BY_NAME_KEY:
                _BY_NAME_KEY[v_name.lower()] = entry


_init_catalog()


def list_ap_districts() -> List[Dict[str, Any]]:
    """Returns all 26 Andhra Pradesh districts with summary metadata."""
    out: List[Dict[str, Any]] = []
    for district_name in sorted(AP_DISTRICTS_CATALOG.keys()):
        meta = AP_DISTRICTS_CATALOG[district_name]
        out.append(
            {
                "district": district_name,
                "state": "Andhra Pradesh",
                "soil_type": meta["soil_type"],
                "major_crops": list(meta["major_crops"]),
                "apmc_mandi": meta["apmc_mandi"],
                "villages_count": len(meta["villages"]),
                "sample_villages": [v[0] for v in meta["villages"][:5]],
            }
        )
    return out


def register_dynamic_ap_village(
    name: str,
    district: str,
    mandal: Optional[str],
    latitude: float,
    longitude: float,
    pincode: Optional[str] = None,
) -> Dict[str, Any]:
    """Caches any geocoded Andhra Pradesh village so weather & feeds resolve its exact GPS."""
    clean_name = name.strip()
    clean_dist = district.strip() or "Guntur"
    clean_mandal = (mandal or clean_name).strip()
    vid = _ap_village_uuid(clean_dist, clean_name)

    dist_meta = AP_DISTRICTS_CATALOG.get(clean_dist)
    if not dist_meta:
        # Partial district name match (e.g. "Guntur District" -> "Guntur")
        for d_key, d_val in AP_DISTRICTS_CATALOG.items():
            if d_key.lower() in clean_dist.lower() or clean_dist.lower() in d_key.lower():
                clean_dist = d_key
                dist_meta = d_val
                break
    dist_meta = dist_meta or AP_DISTRICTS_CATALOG["Guntur"]

    entry = {
        "id": vid,
        "name": clean_name,
        "mandal": clean_mandal,
        "district": clean_dist,
        "state": "Andhra Pradesh",
        "pincode": pincode or "522001",
        "latitude": round(float(latitude), 4),
        "longitude": round(float(longitude), 4),
        "soil_type": dist_meta["soil_type"],
        "major_crops": list(dist_meta["major_crops"]),
        "apmc_mandi": dist_meta["apmc_mandi"],
    }
    _DYNAMIC_GEOCODED_CACHE[str(vid)] = entry
    _DYNAMIC_GEOCODED_CACHE[clean_name.lower()] = entry
    _DYNAMIC_GEOCODED_CACHE[f"{clean_name.lower()}|{clean_dist.lower()}"] = entry
    return entry


def lookup_ap_village(
    village_id: Optional[str] = None,
    village_name: Optional[str] = None,
    district: Optional[str] = None,
) -> Optional[Dict[str, Any]]:
    """Resolves an Andhra Pradesh village entry from curated seed or dynamic geocode cache."""
    if village_id:
        vid_str = str(village_id)
        if vid_str in _BY_ID:
            return _BY_ID[vid_str]
        if vid_str in _DYNAMIC_GEOCODED_CACHE:
            return _DYNAMIC_GEOCODED_CACHE[vid_str]

    if village_name:
        # Handle labels like "Tenali (Guntur)" or "Tenali, Guntur"
        raw = village_name.strip()
        parsed_dist = district
        if "(" in raw and ")" in raw:
            base = raw.split("(", 1)[0].strip()
            inner = raw.split("(", 1)[1].split(")", 1)[0].strip()
            raw = base
            if not parsed_dist:
                parsed_dist = inner
        elif "," in raw:
            parts = [p.strip() for p in raw.split(",")]
            raw = parts[0]
            if len(parts) > 1 and not parsed_dist:
                parsed_dist = parts[1]

        low = raw.lower()
        if parsed_dist:
            pair_key = f"{low}|{parsed_dist.strip().lower()}"
            if pair_key in _BY_NAME_KEY:
                return _BY_NAME_KEY[pair_key]
            if pair_key in _DYNAMIC_GEOCODED_CACHE:
                return _DYNAMIC_GEOCODED_CACHE[pair_key]

        if low in _BY_NAME_KEY:
            return _BY_NAME_KEY[low]
        if low in _DYNAMIC_GEOCODED_CACHE:
            return _DYNAMIC_GEOCODED_CACHE[low]

        # Partial prefix match inside AP catalog
        for item in AP_VILLAGES_LIST:
            if low == item["name"].lower() or (len(low) >= 4 and low in item["name"].lower()):
                if not parsed_dist or parsed_dist.lower() in item["district"].lower():
                    return item

        # If district alone matches a known AP district, return its HQ village metadata
        if parsed_dist:
            for d_name, meta in AP_DISTRICTS_CATALOG.items():
                if parsed_dist.lower() in d_name.lower() or d_name.lower() in parsed_dist.lower():
                    hq = meta["villages"][0]
                    return register_dynamic_ap_village(
                        name=raw,
                        district=d_name,
                        mandal=raw,
                        latitude=hq[2],
                        longitude=hq[3],
                        pincode=hq[4],
                    )
    return None


def resolve_ap_coordinates(
    village_name: Optional[str],
    district: Optional[str] = None,
) -> Optional[Tuple[float, float]]:
    """Returns real WGS84 (lat, lon) if village/district matches Andhra Pradesh."""
    entry = lookup_ap_village(village_name=village_name, district=district)
    if entry:
        return float(entry["latitude"]), float(entry["longitude"])
    return None


async def search_ap_villages(
    q: Optional[str] = None,
    district: Optional[str] = None,
    limit: int = 50,
    enable_live_geocode: bool = True,
) -> List[Dict[str, Any]]:
    """
    Searches across ALL 26 Andhra Pradesh districts and curated mandals/villages.
    When `q` is provided and fewer than 6 curated matches are found (e.g. a smaller
    AP revenue village or hamlet), live-queries Open-Meteo Geocoding filtered strictly
    to Andhra Pradesh, India so EVERY village in Andhra Pradesh is discoverable!
    """
    results: List[Dict[str, Any]] = []
    seen_keys: set[str] = set()

    q_low = (q or "").strip().lower()
    d_low = (district or "").strip().lower()

    for item in AP_VILLAGES_LIST:
        if d_low and d_low != "all" and d_low not in item["district"].lower():
            continue
        if q_low:
            haystack = f"{item['name']} {item['mandal']} {item['district']} {item['pincode']}".lower()
            if q_low not in haystack:
                continue
        key = f"{item['name'].lower()}|{item['district'].lower()}"
        if key not in seen_keys:
            seen_keys.add(key)
            results.append(item)

    # Also include previously geocoded AP villages matching query
    for item in _DYNAMIC_GEOCODED_CACHE.values():
        if d_low and d_low != "all" and d_low not in item["district"].lower():
            continue
        if q_low:
            haystack = f"{item['name']} {item['mandal']} {item['district']}".lower()
            if q_low not in haystack:
                continue
        key = f"{item['name'].lower()}|{item['district'].lower()}"
        if key not in seen_keys:
            seen_keys.add(key)
            results.append(item)

    # Live Open-Meteo Geocoding for ANY Andhra Pradesh village (17,000+ villages!)
    is_testing = os.getenv("TESTING", "").lower() in ("true", "1") or "pytest" in sys.modules
    if enable_live_geocode and not is_testing and q_low and len(q_low) >= 3 and len(results) < 8:
        try:
            async with httpx.AsyncClient(timeout=4.0) as client:
                resp = await client.get(
                    OPEN_METEO_GEOCODE_URL,
                    params={
                        "name": q.strip(),
                        "count": 20,
                        "language": "en",
                        "format": "json",
                    },
                )
                if resp.status_code == 200:
                    geo_items = resp.json().get("results") or []
                    for g in geo_items:
                        if (g.get("country_code") or "").upper() != "IN":
                            continue
                        admin1 = (g.get("admin1") or "").lower()
                        if "andhra pradesh" not in admin1:
                            continue
                        g_name = str(g.get("name") or "").strip()
                        g_dist = str(g.get("admin2") or district or "Andhra Pradesh").strip()
                        g_mandal = str(g.get("admin3") or g_name).strip()
                        if d_low and d_low != "all" and d_low not in g_dist.lower():
                            continue
                        lat = float(g.get("latitude", 16.3067))
                        lon = float(g.get("longitude", 80.4365))
                        entry = register_dynamic_ap_village(
                            name=g_name,
                            district=g_dist,
                            mandal=g_mandal,
                            latitude=lat,
                            longitude=lon,
                        )
                        key = f"{entry['name'].lower()}|{entry['district'].lower()}"
                        if key not in seen_keys:
                            seen_keys.add(key)
                            results.append(entry)
        except Exception as exc:
            logger.debug("Live AP geocoding skipped: %s", exc)

    return results[:limit]
