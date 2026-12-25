"""Check raid progress against a pinned Wago Tools DB2 export.

    python tools/update_raid_progress.py 12.1.7.71586
    python tools/update_raid_progress.py 5.5.4.71317
    python tools/update_raid_progress.py 1.60.1.71619

Review the diff before adding --write. Exit codes are 0 for success, 1 for differences and
2 for invalid data or a failed download. Cached CSVs are grouped by build.
"""
import argparse
from collections import defaultdict
import csv
import difflib
import http.client
from pathlib import Path
import re
import sys
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / 'ElvUI_ShadowLight/Modules/DataTexts/RaidProgress/Data'
CURRENT_SEASON = 505
DIFFICULTIES = (17, 250, 14, 15, 16, 233)  # Raid Finder, World, Normal, Heroic, Mythic

# Mists journal entries lack a DungeonEncounterID. Each raid maps its journal
# boss IDs to the (criteria type, asset) credited for a creature (0) or spell (28).
MISTS_BOSSES = {
    317: {  # Mogu'shan Vaults
        679: (28, 128288), 689: (0, 60009), 682: (0, 60143), 687: (0, 60701), 726: (0, 60410), 677: (0, 60399),
    },
    330: {  # Heart of Fear
        745: (0, 62980), 744: (0, 62543), 713: (0, 62164), 741: (0, 62397), 737: (0, 62511), 743: (0, 62837),
    },
    320: {  # Terrace of Endless Spring
        683: (28, 123900), 742: (28, 123901), 729: (28, 123903), 709: (0, 60999),
    },
    362: {  # Throne of Thunder
        827: (0, 69465), 819: (0, 68476), 816: (0, 69134), 825: (0, 67977), 821: (28, 140353),
        828: (0, 69712), 818: (0, 68036), 820: (0, 69017), 824: (0, 69427), 817: (0, 68078),
        829: (0, 68904), 832: (0, 68397), 831: (28, 140182),
    },
    369: {  # Siege of Orgrimmar
        852: (28, 145889), 849: (0, 71479), 866: (0, 72276), 867: (0, 71734), 868: (0, 72249),
        864: (0, 71466), 856: (0, 71859), 850: (0, 71515), 846: (0, 71454), 870: (28, 145904),
        851: (0, 71529), 865: (0, 71504), 853: (28, 148512), 869: (0, 71865),
    },
}
MISTS_MODES = (3, 4, 5, 6)  # 10 and 25 player Normal, then 10 and 25 player Heroic
FOREVER_RAIDS = {2981: 13, 3052: 8, 249: 1}  # Legacy objectives in Hyjal, Barrow Deeps and Onyxia
FOREVER_CATEGORY = 15594


def load_table(directory, name, fields):
    columns = ('ID', *fields.split())
    result = {}
    with (directory / f'{name}.csv').open(encoding='utf-8-sig', newline='') as stream:
        rows = csv.DictReader(stream)
        missing = set(columns).difference(rows.fieldnames or ())
        if missing:
            raise ValueError(f'{name} is missing columns {sorted(missing)}')
        for row in rows:
            key = int(row['ID'])
            if key in result:
                raise ValueError(f'{name} has duplicate ID {key}')
            result[key] = {k: row[k] if k.endswith('_lang') else int(row[k]) for k in columns}
    if not result:
        raise ValueError(f'{name} is empty')
    return result


def group(table, field):
    groups = defaultdict(list)
    for row in table.values():
        groups[row[field]].append(row)
    return groups


def tree(table, children, root):
    if root:
        yield table[root]
        for child in children.get(root, ()):
            yield from tree(table, children, child['ID'])


def load_rules(read):
    criteria = read('Criteria', 'Type Asset Modifier_tree_ID')
    nodes = read('CriteriaTree', 'Parent CriteriaID')
    children = group(nodes, 'Parent')

    def rules(row):
        return [criteria[node['CriteriaID']] for node in tree(nodes, children, row['Criteria_tree']) if node['CriteriaID']]
    return rules


def load_difficulties(read):
    modifiers = read('ModifierTree', 'Parent Type Asset')
    submods = group(modifiers, 'Parent')

    def difficulties(rule):
        return [m['Asset'] for m in tree(modifiers, submods, rule['Modifier_tree_ID']) if m['Type'] == 68]
    return difficulties


def kill_counters(read):
    rules = load_rules(read)
    difficulties = load_difficulties(read)
    counters = defaultdict(lambda: defaultdict(list))
    for stat in read('Achievement', 'Flags Criteria_tree Instance_ID').values():
        if not stat['Flags'] & 1:  # Statistics have the counter flag.
            continue
        criteria = rules(stat)
        if len(criteria) != 1:
            continue
        rule = criteria[0]
        if rule['Type'] != 165:  # DefeatDungeonEncounter
            continue
        modes = difficulties(rule)
        if len(modes) == 1:
            counters[rule['Asset']][modes[0]].append(stat)
    return counters


def build_catalog(read):
    tiers = read('JournalTier', 'Expansion')
    instances = read('JournalInstance', 'MapID Flags Name_lang')
    maps = read('Map', 'InstanceType')
    modes = group(read('MapDifficulty', 'MapID DifficultyID'), 'MapID')
    journal = group(read('JournalEncounter', 'JournalInstanceID DungeonEncounterID OrderIndex'), 'JournalInstanceID')
    encounters = group(read('DungeonEncounter', 'MapID'), 'MapID')
    loot = group(read('JournalEncounterItem', 'JournalEncounterID DisplaySeasonID'), 'JournalEncounterID')
    seasons = read('DisplaySeason', 'ExpansionID')
    counters = kill_counters(read)
    raids, seasonal = {}, defaultdict(list)
    used = set()
    links = read('JournalTierXInstance', 'JournalTierID JournalInstanceID OrderIndex AvailabilityCondition')
    for link in sorted(links.values(), key=lambda r: (r['JournalTierID'], r['OrderIndex'], r['ID'])):
        tier, raid = link['JournalTierID'], link['JournalInstanceID']
        if tier != CURRENT_SEASON and tiers[tier]['Expansion'] < 1000:  # Dragonflight onward
            continue
        info = instances[raid]
        mid = info['MapID']
        if maps[mid]['InstanceType'] != 2 or info['Flags'] & 2:  # Skip dungeons and outdoor collections.
            continue
        if tier == CURRENT_SEASON:
            seasonal[link['AvailabilityCondition']].append(raid)
            continue

        name = info['Name_lang']
        bosses = sorted(journal[raid], key=lambda r: r['OrderIndex'])
        ids = [boss['DungeonEncounterID'] for boss in bosses]
        map_ids = {row['ID'] for row in encounters[mid]}
        if raid in raids or not ids or len(ids) != len(set(ids)) or not set(ids) <= map_ids:
            raise ValueError(f'{name} has missing, mismatched or duplicate encounters')
        if map_ids.difference(ids):
            print(f'{name} has extra map encounters outside the journal: {sorted(map_ids.difference(ids))}')
        expected = {row['DifficultyID'] for row in modes[mid]} - {220, 241}  # Story, Lorewalking
        if not expected or expected.difference(DIFFICULTIES) or {16, 233} <= expected:
            raise ValueError(f'Review difficulties for {name}: {sorted(expected)}')
        for encounter in ids:
            found = set(counters[encounter])
            if expected != found:
                raise ValueError(f'{name} encounter {encounter}: expected difficulties {sorted(expected)}, got {sorted(found)}')
        stats, mismatches = {}, 0
        for mode in DIFFICULTIES:
            if mode not in expected:
                continue
            values = []
            for encounter in ids:
                matches = counters[encounter][mode]
                if len(matches) != 1 or matches[0]['ID'] in used:
                    raise ValueError(f'{name} encounter {encounter}, difficulty {mode}: expected one unique statistic, got {matches}')
                stat = matches[0]
                used.add(stat['ID'])
                values.append(stat['ID'])
                # Some Undermine statistics use the outdoor map rather than the raid map.
                mismatches += stat['Instance_ID'] != mid
            stats[16 if mode == 233 else mode] = values
        if mismatches:
            print(f'{name}: {mismatches} statistics use a different map ID. Matched by encounter.')
        raids[raid] = (name, [boss['ID'] for boss in bosses], stats)

    # Individual raids can lack seasonal loot. Their availability group shares a season.
    by_season = {}
    for condition, group_ids in seasonal.items():
        tags = {item['DisplaySeasonID'] for raid in group_ids for boss in journal[raid]
                for item in loot[boss['ID']] if item['DisplaySeasonID']}
        if not condition or len(tags) != 1 or not tags <= seasons.keys():
            raise ValueError(f'Review season for raids {group_ids}: found {sorted(tags)}')
        season = tags.pop()
        if season in by_season or len(set(group_ids)) != len(group_ids) or not set(group_ids) <= raids.keys():
            raise ValueError(f'Review raids for season {season}: {group_ids}')
        by_season[season] = group_ids
    if not raids or not by_season:
        raise ValueError('No raids or season mappings found')
    print(f'{len(raids)} raids, {sum(len(bosses) for _, bosses, _ in raids.values())} bosses, '
          f'{len(used)} statistics, {len(by_season)} seasons')
    return raids, by_season


def numbers(values):
    return '{ ' + ', '.join(map(str, values)) + ' }'


def build_mists(read):
    rules = load_rules(read)
    difficulties = load_difficulties(read)
    instances = read('JournalInstance', 'MapID Name_lang')
    maps = {instances[raid]['MapID'] for raid in MISTS_BOSSES}
    journal = read('JournalEncounter', 'JournalInstanceID OrderIndex DifficultyMask')
    encounters = group(journal, 'JournalInstanceID')
    counters = {}
    for stat in read('Achievement', 'Category Flags Criteria_tree Instance_ID').values():
        mid = stat['Instance_ID']
        if mid not in maps or stat['Category'] != 15164 or not stat['Flags'] & 1:
            continue
        # A few final bosses have two alternative criteria for the same kill.
        matches = set()
        for rule in rules(stat):
            modes = difficulties(rule)
            if rule['Type'] not in (0, 28) or len(modes) != 1:
                raise ValueError(f"Check Mists criteria for statistic {stat['ID']}")
            matches.add((mid, modes[0], (rule['Type'], rule['Asset'])))
        if len(matches) != 1:
            raise ValueError(f"Ambiguous Mists statistic {stat['ID']}: {matches}")
        key = matches.pop()
        if key[1] in (7, 14):  # Legacy Raid Finder and Flex records remain in the exports.
            continue
        if key in counters:
            raise ValueError(f'Duplicate Mists statistic for {key}')
        counters[key] = stat['ID']

    raids = {}
    for raid, assets in MISTS_BOSSES.items():
        mid = instances[raid]['MapID']
        name = instances[raid]['Name_lang']
        bosses = sorted(encounters[raid], key=lambda row: row['OrderIndex'])
        # The two factions have separate journal entries for Galakras.
        ids = [boss['ID'] for boss in bosses if boss['ID'] != 881]
        if ids != list(assets):
            raise ValueError(f'Review Mists journal bosses for {name}: {ids}')
        if any(journal[i]['DifficultyMask'] != (12 if i == 831 else -1) for i in ids):
            raise ValueError(f'Review Mists difficulty masks for {name}')
        stats = {}
        for mode in MISTS_MODES:
            # Ra-den is the final encounter and only appears on Heroic.
            eligible = [i for i in ids if i != 831 or mode in (5, 6)]
            stats[mode] = []
            for boss in eligible:
                key = mid, mode, assets[boss]
                if key not in counters:
                    raise ValueError(f'{name} boss {boss} is missing a statistic for difficulty {mode}')
                stats[mode].append(counters.pop(key))
        raids[raid] = name, ids, stats
    if counters:
        raise ValueError(f'Unmatched Mists statistics: {counters}')
    print(f'{len(raids)} raids, {sum(len(ids) for _, ids, _ in raids.values())} bosses, '
          f'{sum(len(row) for _, _, stats in raids.values() for row in stats.values())} statistics')
    return raids


def build_forever(read):
    rules = load_rules(read)
    maps = read('Map', 'InstanceType MapName_lang')
    achievements = read('Achievement', 'Flags Criteria_tree Instance_ID Category')
    # The Legacy objective and the personal kill statistic share the same
    # creature or dungeon encounter ID. Match both variants of each challenge.
    counters = {}
    for stat in achievements.values():
        if stat['Instance_ID'] not in FOREVER_RAIDS or not stat['Flags'] & 1:
            continue
        criteria = rules(stat)
        if len(criteria) != 1 or stat['Flags'] & 0x20000:
            raise ValueError(f"Check Forever statistic {stat['ID']}")
        key = criteria[0]['Type'], criteria[0]['Asset']
        if key in counters:
            raise ValueError(f'Duplicate Forever counter for {key}')
        counters[key] = stat

    challenges = defaultdict(list)
    for row in achievements.values():
        if row['Category'] != FOREVER_CATEGORY:
            continue
        objectives = rules(row)
        keys = {(r['Type'], r['Asset']) for r in objectives}
        matches = keys.intersection(counters)
        if not row['Flags'] & 0x20000 or len(keys) != len(objectives) or len(matches) != 1:
            raise ValueError(f"Review Forever Legacy challenge {row['ID']}")
        stat = counters[matches.pop()]
        mid = stat['Instance_ID']
        if len(keys) != FOREVER_RAIDS[mid]:
            raise ValueError(f"Unexpected objective count on Forever challenge {row['ID']}")
        challenges[mid].append((row['ID'], stat['ID']))

    raids = {}
    for mid, total in FOREVER_RAIDS.items():
        entries = challenges[mid]
        if maps[mid]['InstanceType'] != 2 or len(entries) != 2 or len({s for _, s in entries}) != 1:
            raise ValueError(f'Review Legacy variants for map {mid}: {entries}')
        raids[mid] = maps[mid]['MapName_lang'], sorted(i for i, _ in entries), total, entries[0][1]
    print(f'{len(raids)} raids, {sum(FOREVER_RAIDS.values())} Legacy objectives, {len(raids)} personal kill counters')
    return raids


def render(build, raids, seasons=None):
    flavor = 'Retail' if seasons else 'Mists'
    lines = [
        f'-- Generated by tools/update_raid_progress.py for {flavor} {build}.',
        '-- Journal encounter IDs and per-difficulty statistics use the same boss order.',
        'local SNL = unpack(ElvUI_ShadowLight)',
        'SNL.Datatexts.raidProgress = {',
    ]
    if seasons:
        lines.append('\tseasons = {')
        for season, ids in sorted(seasons.items()):
            lines.append(f'\t\t[{season}] = {numbers(ids)},')
        lines.append('\t},')
    else:
        lines.append(f'\torder = {numbers(raids)},')
    lines.append('\traids = {')
    for raid, (name, bosses, stats) in sorted(raids.items()):
        lines.append(f'\t\t[{raid}] = {{ -- {" ".join(name.split())}')
        lines.append(f'\t\t\tbosses = {numbers(bosses)},')
        for mode, values in stats.items():
            lines.append(f'\t\t\t[{mode}] = {numbers(values)},')
        lines.append('\t\t},')
    return '\n'.join(lines + ['\t},', '}', ''])


def render_forever(build, raids):
    lines = [
        f'-- Generated by tools/update_raid_progress.py for Forever {build}.',
        'local SNL = unpack(ElvUI_ShadowLight)',
        'SNL.Datatexts.raidProgress = {',
        f'\tcategory = {FOREVER_CATEGORY},',
        f'\torder = {numbers(raids)},',
        '\traids = {',
    ]
    for mid, (name, variants, total, counter) in raids.items():
        lines.append(f'\t\t[{mid}] = {{ challenges = {numbers(variants)}, total = {total}, '
                     f'statistic = {counter} }}, -- {" ".join(name.split())}')
    return '\n'.join(lines + ['\t},', '}', ''])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('build', help='Full Retail, Mists or Forever build')
    parser.add_argument('--cache', type=Path, default=ROOT / '.tmp/raid-progress', help='Parent folder for build-specific CSVs')
    parser.add_argument('--write', action='store_true', help='Replace the generated Lua file after validation')
    args = parser.parse_args()
    if not re.fullmatch(r'[0-9]+(?:\.[0-9]+){3}', args.build):
        parser.error('Use a full numeric build')
    if args.build.startswith('1.60.'):
        flavor = 'Forever'
    elif args.build.startswith('5.5.'):
        flavor = 'Mists'
    elif int(args.build.split('.')[0]) >= 10:
        flavor = 'Retail'
    else:
        parser.error('Expected a Retail, Mists (5.5.x) or Forever (1.60.x) build')
    target = DATA / f'{flavor}.lua'
    directory = args.cache / args.build

    def read(name, fields):
        path = directory / f'{name}.csv'
        if path.is_file():
            return load_table(directory, name, fields)
        request = Request(f'https://wago.tools/db2/{name}/csv?build={args.build}',
                          headers={'User-Agent': 'ElvUI-ShadowLight/RaidProgress'})
        with urlopen(request, timeout=45) as response:
            data = response.read()
        path.write_bytes(data)
        try:
            return load_table(directory, name, fields)
        except (ValueError, TypeError, csv.Error):
            path.unlink()
            raise

    try:
        directory.mkdir(parents=True, exist_ok=True)
        if flavor == 'Mists':
            output = render(args.build, build_mists(read))
        elif flavor == 'Forever':
            output = render_forever(args.build, build_forever(read))
        else:
            output = render(args.build, *build_catalog(read))
        existing = target.read_text(encoding='utf-8') if target.exists() else ''
        if output == existing:
            print('Raid progress data is current.')
            return 0
        if not args.write:
            print(''.join(difflib.unified_diff(existing.splitlines(True), output.splitlines(True),
                                               fromfile=target.name, tofile=args.build)))
            print('Review these changes, then run again with --write.')
            return 1
        target.parent.mkdir(parents=True, exist_ok=True)
        temporary = target.with_suffix('.lua.tmp')
        temporary.write_bytes(output.encode('utf-8'))
        temporary.replace(target)
        print(f'Updated {target}')
        return 0
    except (OSError, ValueError, KeyError, TypeError, RecursionError, csv.Error, http.client.HTTPException) as error:
        print(f'Could not update raid progress: {error}', file=sys.stderr)
        return 2


if __name__ == '__main__':
    sys.exit(main())
