import SwiftUI

struct Question { let q: String; let a: [String]; let c: Int; let why: String }
struct Lesson: Identifiable { let id: String; let title: String; let cards: [String]; let qs: [Question] }
struct Course: Identifiable { let id: String; let title: String; let sub: String; let icon: String; let lessons: [Lesson] }

private func Q(_ q: String, _ a: [String], _ c: Int, _ why: String) -> Question { Question(q: q, a: a, c: c, why: why) }

enum LearnContent {
    static let courses: [Course] = [
        Course(id: "focus", title: "Fokus und Gewohnheiten", sub: "Konzentriert arbeiten, Routinen aufbauen", icon: "scope", lessons: [
            Lesson(id: "focus1", title: "Ablenkung kostet Zeit",
                   cards: ["Jeder Wechsel zwischen Aufgaben kostet Energie. Nach einer Unterbrechung dauert es oft viele Minuten, bis du wieder voll im Thema bist.", "Schon ein Handy in Sichtweite kann Konzentration kosten, auch wenn es still ist."],
                   qs: [Q("Was passiert, wenn du oft zwischen Aufgaben wechselst?", ["Du wirst schneller", "Es kostet Zeit und Energie", "Nichts"], 1, "Nach jedem Wechsel musst du dich neu einarbeiten."),
                        Q("Wo liegt dein Handy am besten beim Lernen?", ["Neben dem Laptop", "In der Hand", "Außer Sicht, zum Beispiel im Tresor"], 2, "Was du nicht siehst, lenkt weniger ab."),
                        Q("Multitasking bei anspruchsvollen Aufgaben ist meist...", ["sehr effizient", "ein schneller Wechsel mit Qualitätsverlust", "gut für das Gedächtnis"], 1, "Das Gehirn wechselt nur schnell, es arbeitet nicht parallel."),
                        Q("Was hilft gegen Ablenkung als Erstes?", ["Mehr Kaffee", "Ablenkungen aus der Umgebung entfernen", "Laute Musik mit Text"], 1, "Weniger Reize sind der einfachste Hebel.")]),
            Lesson(id: "focus2", title: "Gewohnheiten bauen",
                   cards: ["Eine Gewohnheit besteht aus Auslöser, Handlung und Belohnung. Wenn du den Auslöser planst, wird sie leichter.", "Starte winzig: Die 2-Minuten-Regel macht den Anfang leicht, zum Beispiel nur eine Minute lesen."],
                   qs: [Q("Woraus besteht eine Gewohnheitsschleife?", ["Auslöser, Handlung, Belohnung", "Plan, Druck, Strafe", "Idee, Geld, Zeit"], 0, "Diese drei Teile wiederholen sich."),
                        Q("Welcher Vorsatz ist am konkretesten?", ["Ich will mehr lernen", "Nach dem Frühstück lerne ich 10 Minuten am Schreibtisch", "Irgendwann am Wochenende"], 1, "Wann und wo machen den Unterschied."),
                        Q("Was bringt die 2-Minuten-Regel?", ["Sie macht den Start leicht", "Sie ersetzt das Training", "Sie spart Geld"], 0, "Der Anfang ist die größte Hürde."),
                        Q("Wie lange dauert eine neue Gewohnheit im Schnitt?", ["Genau 21 Tage", "Immer eine Woche", "Das ist sehr unterschiedlich, oft Monate"], 2, "Die 21 Tage sind ein Mythos, Studien zeigen große Unterschiede.")]),
            Lesson(id: "focus3", title: "Tiefes Arbeiten",
                   cards: ["Arbeite in Blöcken: 25 Minuten fokussiert, 5 Minuten Pause (Pomodoro).", "Lege vorher fest, was im Block fertig werden soll, und schließe alles Unnötige."],
                   qs: [Q("Wie funktioniert die Pomodoro-Technik?", ["25 Min Fokus, 5 Min Pause", "5 Min Fokus, 25 Min Pause", "8 Stunden am Stück"], 0, "Kurze Blöcke halten die Konzentration hoch."),
                        Q("Was machst du vor einem Fokusblock?", ["Alle Tabs öffnen", "Ziel festlegen und Störquellen schließen", "Nachrichten checken"], 1, "Ein klares Ziel und weniger Reize."),
                        Q("Warum helfen Pausen?", ["Sie halten die Konzentration über den Tag stabil", "Sie sind Zeitverschwendung", "Sie ersetzen Schlaf"], 0, "Das Gehirn braucht Erholung."),
                        Q("Was ist Single-Tasking?", ["Eine Sache nach der anderen", "Alles gleichzeitig", "Nur Pausen machen"], 0, "Volle Aufmerksamkeit auf eine Aufgabe.")])
        ]),
        Course(id: "sleep", title: "Schlaf und Energie", sub: "Besser schlafen, tagsüber fit sein", icon: "moon.stars.fill", lessons: [
            Lesson(id: "sleep1", title: "Schlaf-Basics",
                   cards: ["Die meisten Erwachsenen brauchen etwa 7 bis 9 Stunden Schlaf.", "Feste Schlaf- und Aufstehzeiten helfen deiner inneren Uhr, auch am Wochenende."],
                   qs: [Q("Wie viel Schlaf brauchen Erwachsene meist?", ["4 bis 5 Std", "7 bis 9 Std", "11 bis 12 Std"], 1, "Das ist der übliche Richtwert."),
                        Q("Was stabilisiert den Schlafrhythmus?", ["Täglich wechselnde Zeiten", "Feste Zeiten", "Nur Mittagsschlaf"], 1, "Die innere Uhr mag Regelmäßigkeit."),
                        Q("Wobei merkst du Schlafmangel besonders?", ["Bei Konzentration, Stimmung und Reaktion", "Nur beim Sport", "Nie"], 0, "Schlaf wirkt auf fast alles."),
                        Q("Wie ist ein gutes Schlafzimmer?", ["Dunkel, ruhig, eher kühl", "Hell und warm", "Mit laufendem Fernseher"], 0, "Dunkel und kühl hilft beim Einschlafen.")]),
            Lesson(id: "sleep2", title: "Abendroutine",
                   cards: ["Helles Licht und Bildschirme am späten Abend können das Einschlafen verzögern.", "Koffein wirkt viele Stunden nach: Nach dem Mittag lieber verzichten."],
                   qs: [Q("Was verzögert das Einschlafen?", ["Helles Licht spät am Abend", "Ein Glas Wasser", "Dunkelheit"], 0, "Licht hemmt das Schlafhormon."),
                        Q("Koffein am späten Nachmittag...", ["ist für den Schlaf egal", "kann den Schlaf noch stören", "wirkt nur 10 Min"], 1, "Koffein hält mehrere Stunden an."),
                        Q("Was hilft beim Runterkommen?", ["Eine feste ruhige Routine", "Heftige Diskussionen", "Intensiver Sport kurz vor dem Bett"], 0, "Ruhige Rituale signalisieren Schlafenszeit."),
                        Q("Wohin mit dem Handy nachts?", ["Unters Kopfkissen", "Außer Reichweite, zum Beispiel im Tresor", "Auf volle Lautstärke"], 1, "So wirst du nicht geweckt oder verführt.")]),
            Lesson(id: "sleep3", title: "Energie am Tag",
                   cards: ["Tageslicht am Morgen und Bewegung helfen, wach zu werden.", "Kurze Nickerchen von 10 bis 20 Minuten können erfrischen. Längere lassen dich oft benommen zurück."],
                   qs: [Q("Was hilft am Morgen, wach zu werden?", ["Tageslicht und Bewegung", "Sofort Social Media", "Mehrfach Snooze"], 0, "Licht stellt die innere Uhr."),
                        Q("Wie lang ist ein gutes Nickerchen?", ["10 bis 20 Min", "2 Stunden", "Direkt vorm Schlafengehen"], 0, "Kurz genug, um nicht tief einzuschlafen."),
                        Q("Warum ist Trinken wichtig?", ["Schon leichter Flüssigkeitsmangel kann müde machen", "Es hat keinen Effekt", "Es ersetzt Essen"], 0, "Wasser hält dich leistungsfähig."),
                        Q("Was hilft bei einem Mittagstief?", ["Ein kurzer Spaziergang", "Noch ein Kaffee spät abends", "Nichts essen"], 0, "Bewegung und Licht wecken auf.")])
        ]),
        Course(id: "phone", title: "Handy-Kontrolle", sub: "Weniger scrollen, mehr leben", icon: "iphone", lessons: [
            Lesson(id: "phone1", title: "Warum Scrollen fesselt",
                   cards: ["Unendliche Feeds und unvorhersehbare Belohnungen halten dich dran, ähnlich wie bei einem Spielautomaten.", "Je mehr Benachrichtigungen, desto öfter greifst du zum Handy."],
                   qs: [Q("Warum ist endloses Scrollen so fesselnd?", ["Es gibt keinen natürlichen Stopp und unvorhersehbare Belohnungen", "Weil es Pflicht ist", "Weil der Akku leer ist"], 0, "Ohne Ende fehlt das Signal aufzuhören."),
                        Q("Was erhöht die Handynutzung?", ["Viele Benachrichtigungen", "Ausgeschaltete Push-Meldungen", "Das Handy im Tresor"], 0, "Jede Meldung zieht dich zurück."),
                        Q("Was ist eine variable Belohnung?", ["Immer dieselbe Belohnung", "Eine Belohnung, die unvorhersehbar kommt", "Keine Belohnung"], 1, "Unvorhersehbarkeit macht besonders anziehend."),
                        Q("Wann greifen viele zum Handy?", ["Oft aus Gewohnheit bei Langeweile", "Nur bei Anrufen", "Nie"], 0, "Der Griff ist häufig automatisch.")]),
            Lesson(id: "phone2", title: "Tricks gegen Ablenkung",
                   cards: ["Schalte unwichtige Benachrichtigungen aus und räume ablenkende Apps vom Startbildschirm.", "Ein graues Display und ein Ladeplatz außerhalb des Schlafzimmers machen das Handy weniger verlockend."],
                   qs: [Q("Was reduziert Ablenkung?", ["Mehr Push-Meldungen", "Unwichtige Meldungen ausschalten", "Alle Apps auf Seite 1"], 1, "Weniger Reize, weniger Griff zum Handy."),
                        Q("Wo lädst du nachts das Handy?", ["Neben dem Kopf", "Außerhalb des Betts", "Unter dem Kissen"], 1, "Distanz hilft beim Abschalten."),
                        Q("Was macht ein Graustufen-Display?", ["Macht Apps weniger reizvoll", "Spart mobile Daten", "Macht es schneller"], 0, "Farben sind ein starker Reiz."),
                        Q("Was hilft in Lernphasen?", ["Handy in Sichtweite", "Handy außer Sicht, im Tresor", "Handy auf voller Lautstärke"], 1, "Aus den Augen, aus dem Sinn.")]),
            Lesson(id: "phone3", title: "Bildschirmzeit klug nutzen",
                   cards: ["Ersetze Handyzeit durch etwas, das dir gefällt. Nur verbieten klappt selten.", "Die erste Stunde nach dem Aufstehen ohne Handy gibt dir einen ruhigen Start."],
                   qs: [Q("Was klappt besser als reines Verbieten?", ["Ein Ersatz durch eine Alternative", "Mehr Druck", "Strafen"], 0, "Die Lücke muss gefüllt werden."),
                        Q("Warum morgens ohne Handy starten?", ["Du startest ruhiger und selbstbestimmt", "Es ist verboten", "Es spart Strom"], 0, "Du entscheidest, womit der Tag beginnt."),
                        Q("Ein sinnvolles Ziel ist...", ["0 Minuten für immer", "bewusst weniger und mit Plan", "Bildschirmzeit ignorieren"], 1, "Realistische Ziele halten länger."),
                        Q("Was zeigt dir die Bildschirmzeit-Statistik?", ["Wohin deine Zeit geht", "Dein Gewicht", "Das Wetter"], 0, "Wissen ist der erste Schritt.")])
        ]),
        Course(id: "learn", title: "Lernen lernen", sub: "Wissen behalten statt vergessen", icon: "brain.head.profile", lessons: [
            Lesson(id: "learn1", title: "Aktives Abrufen",
                   cards: ["Wissen aus dem Kopf abrufen, zum Beispiel mit Karteikarten oder Quiz, bringt mehr als Wiederlesen.", "Fehler beim Abrufen sind okay: Sie zeigen, was du noch üben musst."],
                   qs: [Q("Was bringt mehr?", ["Text mehrfach lesen", "Sich selbst abfragen", "Text markieren"], 1, "Abrufen stärkt das Gedächtnis."),
                        Q("Fehler beim Üben sind...", ["schlimm", "nützliche Hinweise", "ein Zeichen von Unbegabtheit"], 1, "Sie zeigen deine Lücken."),
                        Q("Karteikarten fördern...", ["Abrufen aus dem Gedächtnis", "Passives Lesen", "Schlaf"], 0, "Frage vorn, Antwort hinten."),
                        Q("Wann fragst du dich am besten ab?", ["Direkt nach dem Lernen und später nochmal", "Nie", "Nur am Prüfungstag"], 0, "Wiederholtes Abrufen festigt.")]),
            Lesson(id: "learn2", title: "Verteiltes Lernen",
                   cards: ["Wiederhole in wachsenden Abständen: nach 1 Tag, 3 Tagen, 1 Woche. Das festigt den Stoff langfristig.", "Viele kurze Einheiten schlagen oft einen langen Marathon am Vortag."],
                   qs: [Q("Was ist verteiltes Lernen?", ["Alles in einer Nacht", "Wiederholen in wachsenden Abständen", "Nie wiederholen"], 1, "Der Abstand verbessert das Behalten."),
                        Q("Warum nicht alles am Vortag lernen?", ["Das Wissen verblasst schneller", "Es ist verboten", "Es kostet Geld"], 0, "Kurzzeitwissen geht schnell verloren."),
                        Q("Gute Wiederholungsabstände?", ["1 Tag, 3 Tage, 1 Woche", "1 Sekunde", "Nur nach 1 Jahr"], 0, "Die Abstände wachsen."),
                        Q("Pausen zwischen Lerneinheiten...", ["helfen dem Gedächtnis", "schaden", "sind egal"], 0, "Das Gehirn festigt in der Pause.")]),
            Lesson(id: "learn3", title: "Feynman-Methode",
                   cards: ["Erkläre ein Thema so einfach, dass es ein Kind versteht.", "Wo du ins Stocken gerätst, sind deine Lücken. Dort lernst du gezielt nach."],
                   qs: [Q("Was ist die Feynman-Methode?", ["Etwas einfach erklären und Lücken finden", "Auswendig lernen", "Nur zuhören"], 0, "Erklären zeigt, was du verstanden hast."),
                        Q("Wofür steht Stocken beim Erklären?", ["Für eine Wissenslücke", "Für Müdigkeit", "Für nichts"], 0, "Genau dort lernst du nach."),
                        Q("Gute Erklärungen nutzen...", ["einfache Worte und Beispiele", "Fachjargon", "viele Fremdwörter"], 0, "Einfach heißt verstanden."),
                        Q("Wem erklärst du es?", ["Einer imaginären Person ohne Vorwissen", "Niemandem", "Nur Experten"], 0, "So bleibt es verständlich.")])
        ]),
        Course(id: "calm", title: "Souverän auftreten", sub: "Gelassen, klar und selbstbewusst", icon: "person.fill", lessons: [
            Lesson(id: "calm1", title: "Körpersprache",
                   cards: ["Aufrechte, offene Haltung, ruhiger Blickkontakt und ein langsamer Sprechrhythmus wirken sicher.", "Hektische Bewegungen und verschränkte Arme können angespannt wirken."],
                   qs: [Q("Was wirkt sicher?", ["Offene Haltung und ruhiger Blickkontakt", "Dauernd nach unten schauen", "Hektisches Zappeln"], 0, "Ruhe strahlt Sicherheit aus."),
                        Q("Wie sprichst du am besten?", ["Sehr schnell", "Ruhig und mit Pausen", "Flüsternd"], 1, "Pausen geben deinen Worten Gewicht."),
                        Q("Wohin mit den Händen?", ["Locker und sichtbar", "Tief in den Taschen vergraben", "Verkrampft verschränkt"], 0, "Entspannte Hände wirken offen."),
                        Q("Was hilft vor einem Auftritt?", ["Tief atmen und aufrichten", "Panik", "Nichts trinken"], 0, "Der Körper beruhigt den Kopf.")]),
            Lesson(id: "calm2", title: "Gelassenheit",
                   cards: ["Langes Ausatmen beruhigt: 4 Sekunden ein, 6 Sekunden aus.", "Nicht alles ist persönlich gemeint. Frag dich: Was kann ich beeinflussen?"],
                   qs: [Q("Welche Atmung beruhigt?", ["Kurz ein, lang aus", "Schnell hecheln", "Luft anhalten"], 0, "Langes Ausatmen senkt die Anspannung."),
                        Q("Gelassen sein heißt...", ["auf das Beeinflussbare zu achten", "alles zu ignorieren", "nie Gefühle zu haben"], 0, "Energie dorthin, wo sie wirkt."),
                        Q("Bei Kritik hilft...", ["nachfragen und sachlich bleiben", "sofort verteidigen", "beleidigt sein"], 0, "So bleibst du im Gespräch."),
                        Q("Was hilft bei Nervosität?", ["Atem verlangsamen, Fokus nach außen", "Mehr Kaffee", "Alles vermeiden"], 0, "Außen schauen lenkt vom Grübeln ab.")]),
            Lesson(id: "calm3", title: "Gespräche",
                   cards: ["Offene Fragen wie \"Wie war...?\" laden zum Erzählen ein.", "Hör zu und lass kleine Pausen zu. Interesse wirkt oft stärker als Selbstdarstellung."],
                   qs: [Q("Welche Frage lädt zum Erzählen ein?", ["Eine offene Frage", "Eine Ja-Nein-Frage", "Eine Suggestivfrage"], 0, "Offene Fragen brauchen mehr als ein Ja."),
                        Q("Was zeigt Interesse?", ["Zuhören und nachfragen", "Unterbrechen", "Aufs Handy schauen"], 0, "Aufmerksamkeit ist das Wichtigste."),
                        Q("Pausen im Gespräch sind...", ["normal und okay", "peinlich", "verboten"], 0, "Stille darf sein."),
                        Q("Selbstsicher wirkt, wer...", ["Interesse an anderen zeigt", "nur von sich redet", "andere übertönt"], 0, "Echtes Interesse überzeugt.")])
        ]),
        Course(id: "money", title: "Geld-Basics", sub: "Budget, Sparen, Zinsen", icon: "eurosign.circle.fill", lessons: [
            Lesson(id: "money1", title: "Budget",
                   cards: ["Eine Faustregel ist 50/30/20: 50 Prozent Fixkosten, 30 Prozent Wünsche, 20 Prozent Sparen. Passe sie an dich an.", "Schreibe zuerst die Fixkosten auf, dann siehst du, wie viel übrig bleibt."],
                   qs: [Q("Was bedeutet 50/30/20?", ["Bedürfnisse, Wünsche, Sparen", "Arbeit, Schlaf, Sport", "Steuern, Miete, Urlaub"], 0, "Eine grobe Aufteilung des Einkommens."),
                        Q("Womit startest du ein Budget?", ["Fixkosten aufschreiben", "Neue Käufe planen", "Schulden ignorieren"], 0, "Erst der Überblick, dann der Plan."),
                        Q("Warum ein Budget?", ["Du behältst den Überblick", "Es ist Pflicht", "Es kostet Geld"], 0, "Du steuerst, wohin dein Geld geht."),
                        Q("Wann sparst du am besten?", ["Direkt nach dem Gehalt, automatisch", "Was am Monatsende übrig ist", "Nie"], 0, "Zuerst an dich selbst zahlen.")]),
            Lesson(id: "money2", title: "Zinseszins",
                   cards: ["Beim Zinseszins bringen auch frühere Zinsen wieder Zinsen. Je länger, desto stärker der Effekt.", "Faustregel 72: Teile 72 durch den Zinssatz, dann siehst du grob die Jahre bis zur Verdopplung."],
                   qs: [Q("Zinseszins heißt...", ["Zinsen auf Zinsen", "doppelte Gebühr", "keine Zinsen"], 0, "Der Effekt wächst mit der Zeit."),
                        Q("Regel der 72 bei 6 Prozent?", ["ca. 12 Jahre", "ca. 6 Jahre", "ca. 72 Jahre"], 0, "72 geteilt durch 6 ergibt 12."),
                        Q("Was verstärkt den Effekt?", ["Früh beginnen", "Spät beginnen", "Nie einzahlen"], 0, "Zeit ist der stärkste Faktor."),
                        Q("Regel der 72 bei 8 Prozent?", ["ca. 9 Jahre", "ca. 8 Jahre", "ca. 18 Jahre"], 0, "72 geteilt durch 8 ergibt 9.")]),
            Lesson(id: "money3", title: "Notgroschen",
                   cards: ["Ein Notgroschen deckt Unerwartetes ab. Üblich sind 3 bis 6 Monatsausgaben auf einem leicht zugänglichen Konto.", "Baue ihn Schritt für Schritt auf, auch mit kleinen Beträgen."],
                   qs: [Q("Wofür ist ein Notgroschen?", ["Für unerwartete Ausgaben", "Für den Urlaub", "Für Aktien"], 0, "Er fängt Überraschungen auf."),
                        Q("Wie viel ist üblich?", ["3 bis 6 Monatsausgaben", "1 Tag", "10 Jahre"], 0, "Ein Puffer für mehrere Monate."),
                        Q("Wo liegt er am besten?", ["Leicht zugänglich", "Für Jahre gesperrt", "Als Bargeld unterm Bett"], 0, "Du musst schnell ran können."),
                        Q("Wie baust du ihn auf?", ["Regelmäßig kleine Beträge", "Gar nicht", "Mit Krediten"], 0, "Konstanz schlägt Größe.")])
        ])
    ]
}

extension Store {
    func finishLesson(_ id: String, correct: Int, xp: Int) -> Int {
        let first = lessonDone[id] == nil
        let gain = first ? xp : max(5, xp / 3)
        addXP(gain)
        lessonDone[id] = max(lessonDone[id] ?? 0, correct)
        return gain
    }
}

enum LearnRoute: Identifiable {
    case lesson(Lesson), chess, puzzles
    var id: String {
        switch self {
        case .lesson(let l): return l.id
        case .chess: return "chess"
        case .puzzles: return "puzzles"
        }
    }
}

struct LearnView: View {
    @EnvironmentObject var s: Store
    @State private var route: LearnRoute?

    var body: some View {
        ZStack {
            BG()
            ScrollView {
                VStack(spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Lernen").font(.title.bold())
                            Text("Kurze Lektionen und Spiele. Alles bringt XP.").foregroundColor(.gray).font(.footnote)
                        }
                        Spacer()
                        Label("\(s.xp)", systemImage: "bolt.fill").foregroundColor(Theme.cyan).font(.headline)
                            .padding(.horizontal, 12).padding(.vertical, 8).background(Capsule().fill(Color.white.opacity(0.1)))
                    }
                    Text("Spiele").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
                    gameCard("Schach", "Spiele gegen die KI in drei Stufen. Sieg bringt 60 XP.", "crown.fill") { route = .chess }
                    gameCard("Schach-Rätsel", "Setze matt in einem Zug. \(s.puzzleDone.count) von \(Puzzles.all.count) gelöst.", "puzzlepiece.fill") { route = .puzzles }
                    Text("Kurse").font(.headline).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6)
                    ForEach(LearnContent.courses) { c in courseCard(c) }
                }
                .padding(20)
            }
        }
        .fullScreenCover(item: $route) { r in
            switch r {
            case .lesson(let l): LessonPlayer(lesson: l)
            case .chess: ChessView()
            case .puzzles: PuzzleView()
            }
        }
    }

    private func gameCard(_ title: String, _ sub: String, _ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Card {
                HStack(spacing: 14) {
                    Image(systemName: icon).font(.title2).foregroundStyle(Theme.glow).frame(width: 44)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title).font(.headline)
                        Text(sub).font(.footnote).foregroundColor(.gray)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundColor(.gray)
                }
            }
        }.buttonStyle(.plain)
    }

    private func courseCard(_ c: Course) -> some View {
        let done = c.lessons.filter { s.lessonDone[$0.id] != nil }.count
        return Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: c.icon).font(.title3).foregroundStyle(Theme.glow).frame(width: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(c.title).font(.headline)
                        Text(c.sub).font(.footnote).foregroundColor(.gray)
                    }
                    Spacer()
                    Text("\(done)/\(c.lessons.count)").font(.footnote.weight(.bold)).foregroundColor(Theme.cyan)
                }
                ForEach(Array(c.lessons.enumerated()), id: \.element.id) { i, l in
                    let finished = s.lessonDone[l.id] != nil
                    let open = i == 0 || s.lessonDone[c.lessons[i - 1].id] != nil
                    Button { route = .lesson(l) } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle().fill(finished ? Theme.cyan : Color.white.opacity(0.1)).frame(width: 34, height: 34)
                                Image(systemName: finished ? "checkmark" : (open ? "play.fill" : "lock.fill"))
                                    .font(.caption.bold()).foregroundColor(finished ? .black : .gray)
                            }
                            Text(l.title).foregroundColor(open ? .white : .gray)
                            Spacer()
                            Text(finished ? "Wiederholen" : "+\(15 + l.qs.count * 5) XP").font(.caption).foregroundColor(.gray)
                        }
                        .padding(10).background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.05)))
                    }
                    .buttonStyle(.plain).disabled(!open)
                }
            }
        }
    }
}

struct LessonPlayer: View {
    @EnvironmentObject var s: Store
    @Environment(\.dismiss) private var dismiss
    let lesson: Lesson
    @State private var i = 0
    @State private var picked: Int?
    @State private var hearts = 3
    @State private var correct = 0
    @State private var state = 0          // 0 läuft, 1 geschafft, 2 keine Herzen mehr
    @State private var gained = 0

    private var total: Int { lesson.cards.count + lesson.qs.count }
    private var inCards: Bool { i < lesson.cards.count }
    private var q: Question { lesson.qs[min(max(0, i - lesson.cards.count), lesson.qs.count - 1)] }

    var body: some View {
        ZStack {
            BG()
            VStack(spacing: 18) {
                HStack(spacing: 14) {
                    Button { dismiss() } label: { Image(systemName: "xmark").font(.headline).foregroundColor(.gray) }
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.1))
                            Capsule().fill(Theme.cyan).frame(width: g.size.width * CGFloat(state == 1 ? 1 : Double(i) / Double(total)))
                        }
                    }.frame(height: 10)
                    HStack(spacing: 3) {
                        ForEach(0..<3, id: \.self) { k in Image(systemName: "heart.fill").foregroundColor(k < hearts ? Color.red : Color.white.opacity(0.15)) }
                    }
                }
                .padding(.horizontal, 20).padding(.top, 12)
                if state == 1 { doneView } else if state == 2 { failView } else if inCards { cardView } else { questionView }
            }
        }
    }

    private var cardView: some View {
        VStack(spacing: 22) {
            Spacer()
            Text(lesson.title).font(.title.bold()).multilineTextAlignment(.center)
            Card { Text(lesson.cards[i]).font(.title3) }.padding(.horizontal, 20)
            Spacer()
            PrimaryButton(title: "Weiter", icon: "chevron.right") { i += 1 }.padding(.horizontal, 30).padding(.bottom, 20)
        }
    }

    private var questionView: some View {
        VStack(spacing: 14) {
            Text(q.q).font(.title2.bold()).multilineTextAlignment(.center).padding(.horizontal, 20).padding(.top, 10)
            VStack(spacing: 10) {
                ForEach(0..<q.a.count, id: \.self) { k in
                    Button { pick(k) } label: {
                        Text(q.a[k]).font(.body.weight(.medium)).multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(16)
                            .background(RoundedRectangle(cornerRadius: 16).fill(fill(k)))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.1)))
                    }.buttonStyle(.plain)
                }
            }.padding(.horizontal, 20)
            Spacer()
            if let p = picked {
                VStack(spacing: 10) {
                    Text(p == q.c ? "Richtig!" : "Nicht ganz.").font(.headline).foregroundColor(p == q.c ? Theme.cyan : .orange)
                    Text(q.why).font(.footnote).foregroundColor(.gray).multilineTextAlignment(.center)
                    PrimaryButton(title: "Weiter", icon: "chevron.right") { next() }
                }.padding(.horizontal, 30).padding(.bottom, 20)
            }
        }
    }

    private func fill(_ k: Int) -> Color {
        guard let p = picked else { return Color.white.opacity(0.07) }
        if k == q.c { return Color.green.opacity(0.35) }
        if k == p { return Color.red.opacity(0.35) }
        return Color.white.opacity(0.04)
    }

    private func pick(_ k: Int) {
        guard picked == nil else { return }
        picked = k
        if k == q.c { correct += 1; Sound.shared.play(.select); Feedback.notify(.success) }
        else { hearts -= 1; Sound.shared.play(.fail); Feedback.notify(.error) }
    }

    private func next() {
        if picked != q.c && hearts <= 0 { state = 2; return }
        picked = nil
        if i + 1 >= total { finish() } else { i += 1 }
    }

    private func finish() {
        let xp = 15 + correct * 5 + (hearts == 3 ? 10 : 0)
        gained = s.finishLesson(lesson.id, correct: correct, xp: xp)
        state = 1
        Sound.shared.play(.success); Feedback.notify(.success)
    }

    private var doneView: some View {
        ZStack {
            VStack(spacing: 16) {
                Spacer()
                Image(systemName: "checkmark.seal.fill").font(.system(size: 80)).foregroundStyle(Theme.glow)
                Text("Lektion geschafft").font(.title.bold())
                Text("\(correct) von \(lesson.qs.count) richtig").foregroundColor(.gray)
                Label("+\(gained) XP", systemImage: "bolt.fill").font(.title2.bold()).foregroundColor(Theme.cyan)
                Spacer()
                PrimaryButton(title: "Fertig", icon: "checkmark") { dismiss() }.padding(.horizontal, 30).padding(.bottom, 20)
            }
            Confetti().allowsHitTesting(false)
        }
    }

    private var failView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "heart.slash.fill").font(.system(size: 70)).foregroundColor(.red)
            Text("Keine Herzen mehr").font(.title.bold())
            Text("Lies die Karten nochmal und versuch es neu.").foregroundColor(.gray)
            Spacer()
            PrimaryButton(title: "Nochmal versuchen", icon: "arrow.clockwise") { i = 0; hearts = 3; correct = 0; picked = nil; state = 0 }
                .padding(.horizontal, 30)
            GhostButton(title: "Schließen", icon: "xmark", sound: .tap) { dismiss() }.padding(.horizontal, 30).padding(.bottom, 20)
        }
    }
}
