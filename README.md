# Hiran'Ankizy — Base de données des paroles

Paroles des cantiques du recueil **« Mihira miaraka amin'i Jesosy »** (fihirana ho an'ny ankizy), en malgache (`mg`).

| | |
|---|---|
| **Éditeur de la base de données** | Groupe Tantely ORION |
| **Copyright (droits d'auteur)** | Imprimerie Adventiste Madagascar |
| **Financé par** | FMSE (Federasiona Madagasikara Atsimo Atsinanana) |
| **Version du schéma** | 1.0.0 |

## Contenu

- 272 cantiques
- 837 strophes (couplets et refrains)
- 3 602 lignes de paroles

Les paroles sont reproduites sans correction orthographique. Les droits sur le contenu appartiennent à Imprimerie Adventiste Madagascar.

## Fichiers disponibles

Tous les fichiers contiennent exactement les mêmes données.

| Fichier | Format | Usage |
|---|---|---|
| `hiran_ankizy_lyrics.sql` | SQL (MySQL / MariaDB) | Création des tables, vues et import des données |
| `hiran_ankizy_lyrics.sqlite` | SQLite | Base prête à ouvrir (application, script, outil graphique) |
| `hiran_ankizy_lyrics.json` | JSON | Échange de données, API, applications web |
| `hiran_ankizy_lyrics.ndjson` | JSON Lines | Un cantique par ligne, traitement en flux |
| `hiran_ankizy_lyrics.yaml` | YAML | Configuration, lecture humaine |
| `hiran_ankizy_lyrics.xml` | XML | Échange avec des systèmes XML |
| `hiran_ankizy_lyrics.toml` | TOML | Configuration |
| `hiran_ankizy_lyrics.toon` | TOON | Format compact pour les modèles de langage |
| `hiran_ankizy_lyrics.csv` | CSV (UTF-8, avec BOM) | Tableur (Excel, LibreOffice), une ligne par ligne de parole |
| `hiran_ankizy_lyrics.html` | HTML | Page autonome avec index et recherche |
| `hiran_ankizy_lyrics.txt` | Texte brut | Lecture simple, impression |

## Structure des données

### Tables (SQL / SQLite)

| Table | Description | Clé primaire |
|---|---|---|
| `database_info` | Métadonnées : éditeur, copyright, financeur (une seule ligne) | `id` |
| `hymns` | Un cantique par ligne : `number`, `title`, `source_file` | `number` |
| `stanzas` | Strophes ordonnées d'un cantique. `kind` = `verse` (couplet) ou `refrain` | `hymn_number`, `position` |
| `stanza_lines` | Lignes ordonnées d'une strophe : `text` | `hymn_number`, `stanza_position`, `position` |

Vues (version SQL uniquement) :

- `v_hymn_lyrics` : paroles complètes dans l'ordre de lecture
- `v_hymn_stats` : nombre de strophes et de lignes par cantique

### Formats hiérarchiques (JSON, YAML, XML, TOML, TOON)

```json
{
  "database_info": {
    "title": "Hiran'Ankizy — Paroles",
    "source_work": "Mihira miaraka amin'i Jesosy",
    "language_code": "mg",
    "editor": "Groupe Tantely ORION",
    "copyright_holder": "Imprimerie Adventiste Madagascar",
    "funded_by": "FMSE (Federasiona Madagasikara Atsimo Atsinanana)",
    "schema_version": "1.0.0"
  },
  "hymns": [
    {
      "number": 1,
      "title": "TIAKO NY MIHIRA",
      "source_file": "lyrics1.html",
      "stanzas": [
        { "position": 1, "kind": "verse", "lines": ["Tiako ny mihira", "..."] }
      ]
    }
  ]
}
```

Dans ces formats, la position d'une ligne est son rang dans la liste `lines` (à partir de 1).

### CSV

Colonnes : `hymn_number`, `title`, `stanza_position`, `stanza_kind`, `line_position`, `line_text`.

## Utilisation

### MySQL / MariaDB

Prérequis : MySQL 8.0.16 ou plus récent, ou MariaDB 10.2.1 ou plus récent, avec InnoDB.

```bash
mysql --default-character-set=utf8mb4 < hiran_ankizy_lyrics.sql
```

Sur un hébergement mutualisé sans droit `CREATE DATABASE`, supprimez les lignes `CREATE DATABASE` et `USE` au début du fichier, puis importez dans une base vide existante.

Le script se termine par un contrôle d'intégrité : chaque ligne doit afficher `OK`.

### SQLite

```bash
sqlite3 hiran_ankizy_lyrics.sqlite "SELECT number, title FROM hymns LIMIT 5;"
```

### Exemples de requêtes

Paroles complètes du cantique 1 :

```sql
SELECT stanza_position, stanza_kind, line_position, line_text
FROM v_hymn_lyrics
WHERE hymn_number = 1
ORDER BY stanza_position, line_position;
```

Recherche dans les titres (MySQL) :

```sql
SELECT number, title FROM hymns WHERE MATCH(title) AGAINST ('jesosy');
```

### Python (JSON)

```python
import json

with open("hiran_ankizy_lyrics.json", encoding="utf-8") as f:
    data = json.load(f)

hymn = data["hymns"][0]
print(hymn["number"], hymn["title"])
```

## Encodage

Tous les fichiers sont en **UTF-8**. Les caractères accentués malgaches (par exemple *tànanao*) doivent être lus avec cet encodage.

## Droits

Contenu : © Imprimerie Adventiste Madagascar.
Base de données éditée par le Groupe Tantely ORION, financée par la FMSE.
