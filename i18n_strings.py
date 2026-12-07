"""Traductions de Ski Suisse (iPhone, Android et Windows).

La clé est le texte français ; chaque ligne donne [anglais, allemand, italien, romanche].
{0}, {1}… sont remplacés par des valeurs (nombres, noms, liens).
Après une modification :  python3 i18n_strings.py   (écrit SkiSuisse/i18n.json et android/assets/i18n.json)
"""
import json, os

S = {
# --- Général
"Rechercher une station": ["Search for a resort", "Skigebiet suchen", "Cerca una stazione", "Tschertgar in lieu da skis"],
"Fond de carte": ["Base map", "Kartenhintergrund", "Sfondo della mappa", "Fund da la charta"],
"Filtres": ["Filters", "Filter", "Filtri", "Filters"],
"Vue 3D": ["3D view", "3D-Ansicht", "Vista 3D", "Vista 3D"],
"Ma position": ["My location", "Mein Standort", "La mia posizione", "Mia posiziun"],
"Toute la Suisse": ["All of Switzerland", "Ganze Schweiz", "Tutta la Svizzera", "Tut la Svizra"],
"Chargement des pistes suisses…": ["Loading Swiss slopes…", "Schweizer Pisten werden geladen…", "Caricamento delle piste svizzere…", "Las pistas svizras vegnan chargiadas…"],
"{0} Mo": ["{0} MB", "{0} MB", "{0} MB", "{0} MB"],
"Erreur de chargement": ["Loading error", "Fehler beim Laden", "Errore di caricamento", "Errur durant chargiar"],
"Retour": ["Back", "Zurück", "Indietro", "Enavos"],
"Fermer": ["Close", "Schliessen", "Chiudi", "Serrar"],
"OK": ["OK", "OK", "OK", "OK"],
"Annuler": ["Cancel", "Abbrechen", "Annulla", "Interrumper"],
"Oui": ["Yes", "Ja", "Sì", "Gea"],
"Non": ["No", "Nein", "No", "Na"],
"Sans nom": ["Unnamed", "Ohne Namen", "Senza nome", "Senza num"],
"Rien à afficher": ["Nothing to show", "Nichts anzuzeigen", "Niente da mostrare", "Nagut da mussar"],

# --- Catégories et difficultés
"Pistes débutant": ["Beginner slopes", "Anfängerpisten", "Piste per principianti", "Pistas per principiants"],
"Pistes bleues": ["Blue slopes", "Blaue Pisten", "Piste blu", "Pistas blauas"],
"Pistes rouges": ["Red slopes", "Rote Pisten", "Piste rosse", "Pistas cotschnas"],
"Pistes noires": ["Black slopes", "Schwarze Pisten", "Piste nere", "Pistas nairas"],
"Pistes expertes": ["Expert slopes", "Expertenpisten", "Piste per esperti", "Pistas per experts"],
"Itinéraires / freeride": ["Ski routes / freeride", "Skirouten / Freeride", "Itinerari / freeride", "Itineraris / freeride"],
"Pistes non classées": ["Unclassified slopes", "Nicht klassierte Pisten", "Piste non classificate", "Pistas betg classifitgadas"],
"Ski de fond": ["Cross-country skiing", "Langlauf", "Sci di fondo", "Passlung"],
"Luge": ["Sledging", "Schlitteln", "Slittino", "Sliusar"],
"Randonnée / raquettes": ["Ski touring / snowshoes", "Skitouren / Schneeschuhe", "Scialpinismo / racchette", "Turas cun skis / chalzers da naiv"],
"Remontées mécaniques": ["Ski lifts", "Bergbahnen und Lifte", "Impianti di risalita", "Pendicularas e runals"],
"Débutant": ["Beginner", "Anfänger", "Principiante", "Principiant"],
"Bleue": ["Blue", "Blau", "Blu", "Blau"],
"Rouge": ["Red", "Rot", "Rossa", "Cotschna"],
"Noire": ["Black", "Schwarz", "Nera", "Naira"],
"Experte": ["Expert", "Experten", "Esperti", "Experts"],
"Extrême": ["Extreme", "Extrem", "Estrema", "Extrema"],
"Itinéraire / freeride": ["Ski route / freeride", "Skiroute / Freeride", "Itinerario / freeride", "Itinerari / freeride"],
"Itinéraire": ["Ski route", "Skiroute", "Itinerario", "Itinerari"],
"Autre": ["Other", "Andere", "Altro", "Auter"],
"Non classée": ["Unclassified", "Nicht klassiert", "Non classificata", "Betg classifitgada"],
"Piste {0}": ["Slope {0}", "Piste {0}", "Pista {0}", "Pista {0}"],

# --- Remontées
"Remontée": ["Lift", "Lift", "Impianto", "Pendiculara"],
"Téléphérique": ["Cable car", "Luftseilbahn", "Funivia", "Pendiculara"],
"Télécabine": ["Gondola", "Gondelbahn", "Cabinovia", "Telecabina"],
"Télémix": ["Chair-gondola combo", "Kombibahn", "Impianto misto", "Implant cumbinà"],
"Télésiège": ["Chairlift", "Sesselbahn", "Seggiovia", "Sutgera"],
"Téléski (archet)": ["T-bar lift", "Bügellift", "Sciovia (ancora)", "Runal (stanga)"],
"Téléski (ancre)": ["J-bar lift", "Einerbügellift", "Sciovia (ancora singola)", "Runal (stanga singula)"],
"Téléski (assiette)": ["Platter lift", "Tellerlift", "Sciovia (piattello)", "Runal (taglier)"],
"Téléski": ["Drag lift", "Skilift", "Sciovia", "Runal"],
"Fil-neige": ["Rope tow", "Seillift", "Manovia", "Runal da corda"],
"Tapis roulant": ["Magic carpet", "Zauberteppich", "Tappeto mobile", "Tapet rullant"],
"Funiculaire": ["Funicular", "Standseilbahn", "Funicolare", "Funicular"],
"Train de montagne": ["Mountain railway", "Bergbahn (Zug)", "Treno di montagna", "Tren da muntogna"],

# --- Préparation des pistes
"Classique": ["Classic", "Klassisch", "Classico", "Classic"],
"Skating": ["Skating", "Skating", "Skating", "Skating"],
"Classique + skating": ["Classic + skating", "Klassisch + Skating", "Classico + skating", "Classic + skating"],
"Non damée (hors-piste)": ["Ungroomed (off-piste)", "Nicht präpariert (Freeride)", "Non battuta (fuoripista)", "Betg preparada (ordaifor pista)"],
"Bosses": ["Moguls", "Buckelpiste", "Gobbe", "Bigniuns"],
"Tracée en motoneige": ["Tracked by snowmobile", "Mit Motorschlitten gespurt", "Tracciata con motoslitta", "Fatg cun scooter da naiv"],

# --- Fiche station
"Site web": ["Website", "Website", "Sito web", "Pagina d'internet"],
"Pistes alpines": ["Alpine slopes", "Alpine Pisten", "Piste alpine", "Pistas alpinas"],
"Remontées": ["Lifts", "Anlagen", "Impianti", "Pendicularas"],
"Altitude": ["Altitude", "Höhe", "Altitudine", "Autezza"],
"Dénivelé": ["Vertical drop", "Höhendifferenz", "Dislivello", "Differenza d'autezza"],
"Pistes": ["Slopes", "Pisten", "Piste", "Pistas"],
"Pistes ({0})": ["Slopes ({0})", "Pisten ({0})", "Piste ({0})", "Pistas ({0})"],
"Remontées ({0})": ["Lifts ({0})", "Anlagen ({0})", "Impianti ({0})", "Pendicularas ({0})"],
"Liste": ["List", "Liste", "Elenco", "Glista"],
"Filtrer par nom ou numéro": ["Filter by name or number", "Nach Name oder Nummer filtern", "Filtra per nome o numero", "Filtrar tenor num u numer"],
"Données : © contributeurs OpenStreetMap, via OpenSkiMap.": ["Data: © OpenStreetMap contributors, via OpenSkiMap.", "Daten: © OpenStreetMap-Mitwirkende, via OpenSkiMap.", "Dati: © contributori di OpenStreetMap, tramite OpenSkiMap.", "Datas: © collavuraturs dad OpenStreetMap, via OpenSkiMap."],
"{0} m de dénivelé": ["{0} m vertical drop", "{0} m Höhendifferenz", "{0} m di dislivello", "{0} m differenza d'autezza"],
"{0} de pistes": ["{0} of slopes", "{0} Pisten", "{0} di piste", "{0} pistas"],

# --- Fiche piste
"Voir la piste en 3D": ["See the slope in 3D", "Piste in 3D ansehen", "Vedi la pista in 3D", "Guardar la pista en 3D"],
"Longueur": ["Length", "Länge", "Lunghezza", "Lunghezza"],
"Pente moyenne": ["Average gradient", "Mittlere Steilheit", "Pendenza media", "Pendenza media"],
"Pente max": ["Max gradient", "Max. Steilheit", "Pendenza massima", "Pendenza maximala"],
"Départ": ["Start", "Start", "Partenza", "Partenza"],
"Arrivée": ["Finish", "Ziel", "Arrivo", "Arrivada"],
"Profil": ["Profile", "Profil", "Profilo", "Profil"],
"Type": ["Type", "Typ", "Tipo", "Tip"],
"Préparation": ["Grooming", "Präparierung", "Preparazione", "Preparaziun"],
"Éclairée la nuit": ["Floodlit at night", "Nachts beleuchtet", "Illuminata di notte", "Illuminada la notg"],
"Enneigement artificiel": ["Snowmaking", "Technische Beschneiung", "Innevamento programmato", "Naiv artifiziala"],
"Altitudes issues d'un modèle de terrain : elles peuvent différer de quelques mètres du balisage officiel. Données © OpenStreetMap / OpenSkiMap.": [
    "Altitudes come from a terrain model and may differ by a few metres from the official signs. Data © OpenStreetMap / OpenSkiMap.",
    "Höhen stammen aus einem Geländemodell und können einige Meter von der offiziellen Signalisation abweichen. Daten © OpenStreetMap / OpenSkiMap.",
    "Le altitudini provengono da un modello del terreno e possono differire di qualche metro dalla segnaletica ufficiale. Dati © OpenStreetMap / OpenSkiMap.",
    "Las autezzas derivan d'in model dal terren e pon divergiar in pèr meters da la signalisaziun uffiziala. Datas © OpenStreetMap / OpenSkiMap."],

# --- Fiche remontée
"Voir en 3D": ["See in 3D", "In 3D ansehen", "Vedi in 3D", "Guardar en 3D"],
"Gare aval": ["Bottom station", "Talstation", "Stazione a valle", "Staziun da la val"],
"Gare amont": ["Top station", "Bergstation", "Stazione a monte", "Staziun dal piz"],
"Durée du trajet": ["Ride time", "Fahrzeit", "Durata del tragitto", "Durada dal viadi"],
"Vitesse moyenne": ["Average speed", "Mittlere Geschwindigkeit", "Velocità media", "Sveltezza media"],
"Débit": ["Capacity", "Förderleistung", "Portata", "Capacitad"],
"{0} pers./h": ["{0} people/h", "{0} Pers./h", "{0} pers./h", "{0} pers./h"],
"Places": ["Seats", "Plätze", "Posti", "Plazzas"],
"Chauffé": ["Heated", "Beheizt", "Riscaldata", "Stgaudà"],
"Bulle de protection": ["Weather hood", "Wetterschutzhaube", "Cupola di protezione", "Cupla da protecziun"],
"Débit, durée et places sont saisis par la communauté OpenStreetMap et peuvent manquer.": [
    "Capacity, ride time and seats are entered by the OpenStreetMap community and may be missing.",
    "Förderleistung, Fahrzeit und Plätze werden von der OpenStreetMap-Community erfasst und können fehlen.",
    "Portata, durata e posti sono inseriti dalla comunità OpenStreetMap e possono mancare.",
    "Capacitad, durada e plazzas vegnan endatadas da la cuminanza OpenStreetMap e pon mancar."],

# --- Recherche
"Stations suisses": ["Swiss resorts", "Schweizer Skigebiete", "Stazioni svizzere", "Lieus da skis svizzers"],
"{0} stations": ["{0} resorts", "{0} Skigebiete", "{0} stazioni", "{0} lieus da skis"],
"{0} remontées": ["{0} lifts", "{0} Anlagen", "{0} impianti", "{0} pendicularas"],
"Trier": ["Sort", "Sortieren", "Ordina", "Zavrar"],
"Plus de km": ["Most km", "Meiste km", "Più km", "Il pli bler km"],
"Plus de kilomètres": ["Most kilometres", "Meiste Kilometer", "Più chilometri", "Il pli bler kilometers"],
"Plus haute": ["Highest", "Höchste", "Più alta", "Il pli aut"],
"Plus haute altitude": ["Highest altitude", "Höchste Lage", "Altitudine più alta", "L'autezza la pli gronda"],
"Nom A–Z": ["Name A–Z", "Name A–Z", "Nome A–Z", "Num A–Z"],
"Nom (A–Z)": ["Name (A–Z)", "Name (A–Z)", "Nome (A–Z)", "Num (A–Z)"],
"Canton": ["Canton", "Kanton", "Cantone", "Chantun"],

# --- Affichage et fonds de carte
"Affichage": ["Display", "Anzeige", "Visualizzazione", "Visualisaziun"],
"Satellite": ["Satellite", "Satellit", "Satellite", "Satellit"],
"Satellite + noms": ["Satellite + names", "Satellit + Namen", "Satellite + nomi", "Satellit + nums"],
"Carte d’hiver": ["Winter map", "Winterkarte", "Carta invernale", "Charta d'enviern"],
"Carte": ["Map", "Karte", "Carta", "Charta"],
"Plan": ["Map", "Karte", "Mappa", "Charta"],
"Ski alpin": ["Alpine skiing", "Ski alpin", "Sci alpino", "Skis alpins"],
"Autres": ["Others", "Andere", "Altri", "Auters"],
"Tout afficher": ["Show all", "Alle anzeigen", "Mostra tutto", "Mussar tut"],
"Par défaut": ["Default", "Standard", "Predefinito", "Standard"],
"Clique sur une piste ou une remontée pour voir sa fiche. Clic droit et glisser : incliner et tourner la carte.": [
    "Click a slope or lift to see its details. Right-click and drag to tilt and rotate the map.",
    "Klicke auf eine Piste oder Anlage, um Details zu sehen. Rechtsklick und ziehen: Karte neigen und drehen.",
    "Clicca su una pista o un impianto per vederne i dettagli. Clic destro e trascina: inclina e ruota la mappa.",
    "Clicca sin ina pista u pendiculara per vesair ils detagls. Clic dretg e trair: inclinar e volver la charta."],
"Touche une piste ou une remontée pour voir sa fiche. À deux doigts : glisse vers le haut pour incliner la carte, tourne pour pivoter.": [
    "Tap a slope or lift to see its details. With two fingers: swipe up to tilt the map, twist to rotate it.",
    "Tippe auf eine Piste oder Anlage, um Details zu sehen. Mit zwei Fingern: nach oben wischen zum Neigen, drehen zum Drehen.",
    "Tocca una pista o un impianto per vederne i dettagli. Con due dita: scorri verso l'alto per inclinare la mappa, ruota per girarla.",
    "Tutga ina pista u pendiculara per vesair ils detagls. Cun dus dets: stritgar ensi per inclinar la charta, volver per la girar."],
"Touche une piste ou une remontée sur la carte pour voir sa fiche. Incline la carte à deux doigts pour la vue 3D.": [
    "Tap a slope or lift on the map to see its details. Tilt the map with two fingers for the 3D view.",
    "Tippe auf der Karte auf eine Piste oder Anlage, um Details zu sehen. Neige die Karte mit zwei Fingern für die 3D-Ansicht.",
    "Tocca una pista o un impianto sulla mappa per vederne i dettagli. Inclina la mappa con due dita per la vista 3D.",
    "Tutga ina pista u pendiculara sin la charta per vesair ils detagls. Inclinescha la charta cun dus dets per la vista 3D."],

# --- Position
"Position indisponible": ["Location unavailable", "Standort nicht verfügbar", "Posizione non disponibile", "Posiziun betg disponibla"],
"Recherche de ta position…": ["Finding your location…", "Dein Standort wird gesucht…", "Ricerca della tua posizione…", "Tia posiziun vegn tschertgada…"],
"Position refusée ou introuvable": ["Location denied or not found", "Standort verweigert oder nicht gefunden", "Posizione negata o non trovata", "Posiziun refusada u betg chattada"],
"Position désactivée": ["Location turned off", "Standort deaktiviert", "Posizione disattivata", "Posiziun deactivada"],
"Ouvrir les réglages": ["Open Settings", "Einstellungen öffnen", "Apri Impostazioni", "Avrir ils parameters"],
"Pour te voir sur la carte, autorise Ski Suisse à utiliser ta position dans les réglages de l'iPhone.": [
    "To see yourself on the map, allow Ski Suisse to use your location in the iPhone settings.",
    "Damit du dich auf der Karte siehst, erlaube Ski Suisse in den iPhone-Einstellungen, deinen Standort zu verwenden.",
    "Per vederti sulla mappa, consenti a Ski Suisse di usare la tua posizione nelle impostazioni dell'iPhone.",
    "Per ta vesair sin la charta, lubescha a Ski Suisse d'utilisar tia posiziun en ils parameters da l'iPhone."],

# --- État des pistes en direct
"Chargement de l'état des pistes…": ["Loading slope status…", "Pistenstatus wird geladen…", "Caricamento dello stato delle piste…", "Il stadi da las pistas vegn chargià…"],
"État des pistes indisponible pour le moment (pas de connexion ?).": ["Slope status unavailable right now (no connection?).", "Pistenstatus zurzeit nicht verfügbar (keine Verbindung?).", "Stato delle piste al momento non disponibile (nessuna connessione?).", "Il stadi da las pistas n'è actualmain betg disponibel (nagina connexiun?)."],
"État des pistes": ["Slope status", "Pistenstatus", "Stato delle piste", "Stadi da las pistas"],
"Bulletin {0}": ["Report {0}", "Bericht {0}", "Bollettino {0}", "Rapport {0}"],
"Station ouverte": ["Resort open", "Skigebiet offen", "Stazione aperta", "Lieu da skis avert"],
"Station fermée": ["Resort closed", "Skigebiet geschlossen", "Stazione chiusa", "Lieu da skis serrà"],
"Pas de bulletin": ["No report", "Kein Bericht", "Nessun bollettino", "Nagin rapport"],
"ouverte": ["open", "offen", "aperta", "avert"],
"fermée": ["closed", "geschlossen", "chiusa", "serrà"],
"pas de bulletin": ["no report", "kein Bericht", "nessun bollettino", "nagin rapport"],
"Saison : du {0} au {1}": ["Season: {0} to {1}", "Saison: {0} bis {1}", "Stagione: dal {0} al {1}", "Stagiun: dals {0} fin ils {1}"],
"Saison : dès le {0}": ["Season: from {0}", "Saison: ab {0}", "Stagione: dal {0}", "Stagiun: a partir dals {0}"],
"Saison : jusqu'au {0}": ["Season: until {0}", "Saison: bis {0}", "Stagione: fino al {0}", "Stagiun: fin ils {0}"],
"Le détail piste par piste n'est pas publié pour cette station.": ["Slope-by-slope details aren't published for this resort.", "Für dieses Skigebiet gibt es keine Angaben Piste für Piste.", "Per questa stazione il dettaglio pista per pista non è pubblicato.", "Per quest lieu da skis na vegnan ils detagls da mintga pista betg publitgads."],
"{0} ouvertes": ["{0} open", "{0} offen", "{0} aperte", "{0} avertas"],
"{0} fermées": ["{0} closed", "{0} geschlossen", "{0} chiuse", "{0} serradas"],
"{0} en préparation": ["{0} being prepared", "{0} in Vorbereitung", "{0} in preparazione", "{0} en preparaziun"],
"Horaires des remontées": ["Lift opening hours", "Betriebszeiten der Anlagen", "Orari degli impianti", "Uras d'avertura da las pendicularas"],
"Site de la station ›": ["Resort website ›", "Website des Skigebiets ›", "Sito della stazione ›", "Pagina dal lieu da skis ›"],
"Non publiés": ["Not published", "Nicht veröffentlicht", "Non pubblicati", "Betg publitgadas"],
"Toutes les remontées et pistes du bulletin": ["All lifts and slopes in the report", "Alle Anlagen und Pisten des Berichts", "Tutti gli impianti e le piste del bollettino", "Tut las pendicularas e pistas dal rapport"],
"État en direct : {0}. Source non officielle, mise à jour quelques fois par jour : vérifie auprès de la station avant de partir. Les points sur le plan sont placés en reliant les pistes par leur numéro, certaines restent sans point.": [
    "Live status: {0}. Unofficial source, updated a few times a day: check with the resort before you go. Dots on the plan are placed by matching slope numbers, so some slopes have no dot.",
    "Live-Status: {0}. Inoffizielle Quelle, einige Male pro Tag aktualisiert: Erkundige dich vor der Abfahrt beim Skigebiet. Die Punkte auf dem Plan werden über die Pistennummern zugeordnet, manche Pisten haben keinen Punkt.",
    "Stato in diretta: {0}. Fonte non ufficiale, aggiornata alcune volte al giorno: verifica con la stazione prima di partire. I punti sulla mappa sono collegati tramite il numero delle piste, alcune restano senza punto.",
    "Stadi actual: {0}. Funtauna betg uffiziala, actualisada intgins mais per di: s'infurmescha tar il lieu da skis avant che partir. Ils puncts sin il plan vegnan collocads tenor il numer da las pistas, intginas restan senza punct."],

# --- Webcams
"Webcams": ["Webcams", "Webcams", "Webcam", "Webcams"],
"ajouter une webcam": ["add a webcam", "Webcam hinzufügen", "aggiungi una webcam", "agiuntar ina webcam"],
"Webcams fournies par {0} — {1}. Touche une image pour la voir en grand et en accéléré.": [
    "Webcams provided by {0} — {1}. Tap an image to see it full size and as a timelapse.",
    "Webcams bereitgestellt von {0} — {1}. Tippe auf ein Bild, um es gross und im Zeitraffer zu sehen.",
    "Webcam fornite da {0} — {1}. Tocca un'immagine per vederla in grande e in time-lapse.",
    "Webcams messas a disposiziun da {0} — {1}. Tutga in maletg per al vesair grond ed en accelerà."],

# --- Réglages et avis
"Réglages": ["Settings", "Einstellungen", "Impostazioni", "Parameters"],
"Langue": ["Language", "Sprache", "Lingua", "Lingua"],
"Ton avis": ["Your feedback", "Deine Meinung", "Il tuo parere", "Tia opiniun"],
"Donner mon avis": ["Send feedback", "Feedback geben", "Invia un parere", "Dar mia opiniun"],
"Une idée, un bug, une station qui manque ? Dis-le-nous !": ["An idea, a bug, a missing resort? Let us know!", "Eine Idee, ein Fehler, ein fehlendes Skigebiet? Sag es uns!", "Un'idea, un errore, una stazione che manca? Faccelo sapere!", "Ina idea, in sbagl, in lieu da skis che manca? Di quai a nus!"],
"Écris ton message ici…": ["Write your message here…", "Schreib deine Nachricht hier…", "Scrivi qui il tuo messaggio…", "Scriva qua tia messadi…"],
"Envoyer par e-mail": ["Send by email", "Per E-Mail senden", "Invia per e-mail", "Trametter per e-mail"],
"Ton app mail s'ouvre avec ton message : il ne reste qu'à l'envoyer.": ["Your mail app opens with your message: just send it.", "Deine Mail-App öffnet sich mit deiner Nachricht: Du musst sie nur noch senden.", "La tua app di posta si apre con il messaggio: devi solo inviarlo.", "Tia app dad e-mail s'avra cun tia messadi: ti stos mo pli al trametter."],
"Aucune app mail n'est configurée. Écris-nous à {0}.": ["No mail app is set up. Write to us at {0}.", "Keine Mail-App eingerichtet. Schreib uns an {0}.", "Nessuna app di posta configurata. Scrivici a {0}.", "Nagina app dad e-mail n'è installada. Scriva a nus a {0}."],
"Avis sur Ski Suisse": ["Ski Suisse feedback", "Feedback zu Ski Suisse", "Parere su Ski Suisse", "Opiniun davart Ski Suisse"],
"Version {0}": ["Version {0}", "Version {0}", "Versione {0}", "Versiun {0}"],
"Appareil": ["Device", "Gerät", "Dispositivo", "Apparat"],
"À propos": ["About", "Über", "Informazioni", "Davart"],
"Carte 3D des pistes de ski suisses. Données © OpenStreetMap / OpenSkiMap, swisstopo, LiftRadar, Windy.": [
    "3D map of Swiss ski slopes. Data © OpenStreetMap / OpenSkiMap, swisstopo, LiftRadar, Windy.",
    "3D-Karte der Schweizer Skipisten. Daten © OpenStreetMap / OpenSkiMap, swisstopo, LiftRadar, Windy.",
    "Mappa 3D delle piste da sci svizzere. Dati © OpenStreetMap / OpenSkiMap, swisstopo, LiftRadar, Windy.",
    "Charta 3D da las pistas da skis svizras. Datas © OpenStreetMap / OpenSkiMap, swisstopo, LiftRadar, Windy."],
"Le romanche est traduit au mieux : signale-nous les erreurs !": [
    "Romansh is translated as best we can: please report mistakes!",
    "Rätoromanisch ist nach bestem Wissen übersetzt: Melde uns Fehler!",
    "Il romancio è tradotto al meglio: segnalaci gli errori!",
    "Il rumantsch è translatà uschè bain sco pussaivel: annunzia ils sbagls a nus!"],
}

LANGS = ['en', 'de', 'it', 'rm']

if __name__ == '__main__':
    out = {fr: dict(zip(LANGS, tr)) for fr, tr in S.items()}
    for fr, tr in out.items():
        assert len(tr) == 4, fr
        for t in tr.values():
            assert t.count('{') == fr.count('{'), (fr, t)
    text = json.dumps(out, ensure_ascii=False, indent=0, sort_keys=True)
    root = os.path.dirname(os.path.abspath(__file__))
    for p in ('SkiSuisse/i18n.json', 'android/assets/i18n.json'):
        with open(os.path.join(root, p), 'w', encoding='utf-8', newline='\n') as f:
            f.write(text + '\n')
    print(len(out), 'textes en', 1 + len(LANGS), 'langues')
