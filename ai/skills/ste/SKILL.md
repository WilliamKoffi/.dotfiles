---
name: ste
description: Rédige en français contrôlé, inspiré de l'ASD-STE100 (Simplified Technical English), pour les manuels techniques, procédures de maintenance, consignes de sécurité, notices et instructions pas à pas. Utilise ce skill dès que l'utilisateur demande une procédure, une notice, des instructions de maintenance ou de montage, une check-list, un texte « simple et clair », « style STE », « langue contrôlée », « phrases courtes », ou quand il veut réécrire un texte technique pour qu'il soit sans ambiguïté, même s'il ne mentionne pas le mot STE. Utilise-le aussi pour simplifier un texte technique existant, traduire une procédure vers un français plus strict, ou vérifier qu'un texte respecte ces règles.
---

# Français contrôlé (inspiré de l'ASD-STE100)

Ce skill sert à écrire des textes techniques en français qui ne laissent aucune place à l'interprétation. L'objectif est qu'un lecteur qui maîtrise mal la langue, ou qui lit dans un environnement difficile, comprenne du premier coup.

Le modèle de référence est l'ASD-STE100, une langue contrôlée née dans l'aéronautique. Ce standard est écrit pour l'anglais. Ce skill en reprend la logique et l'adapte au français. Il ne s'agit donc pas d'une transposition officielle mot à mot. Viser environ 80 % des règles suffit, et les règles ci-dessous sont celles à appliquer.

## Principes de base

1. **Une idée par phrase.** Si une phrase contient deux actions, coupe-la.
2. **Phrases courtes.** Maximum 20 mots. Vise 8 à 15 mots pour les instructions.
3. **Voix active.** Le sujet fait l'action. Évite « est effectué », « doit être vérifié ». Écris « Vérifiez le niveau d'huile ».
4. **Impératif pour les procédures.** Chaque étape commence par un verbe à l'infinitif ou à l'impératif, à la forme « vous » : « Retirez le capot. » ou « Retirer le capot. » Choisis une forme et garde-la dans tout le document.
5. **Un mot, un sens.** Un terme technique désigne toujours la même chose. N'utilise jamais deux mots différents pour la même pièce ou la même action. Si le document dit « vis », ne dit pas plus loin « boulon » pour la même pièce.
6. **Mots simples.** Préfère le mot courant, sauf si un terme technique est imposé. Pas de mots figurés, pas d'expressions idiomatiques.
7. **Zéro remplissage.** Supprime « il convient de noter que », « en effet », « de manière générale », « il est important de », « veuillez bien », les adverbes d'insistance inutiles et les répétitions.
8. **Pas d'ambiguïté sur les pronoms.** Remplace « il », « cela », « ceci » par le nom quand le référent n'est pas évident dans la même phrase.

## Verbes de prescription

Ces verbes ont un sens fixe. Ne les remplace pas par des synonymes.

- **doit** / **ne doit pas** : obligation ou interdiction.
- **devez** / **ne devez pas** : obligation ou interdiction adressée au lecteur.
- **peut** : option permise.
- **recommandé** : conseil, sans obligation.

Évite « il faut », « il est nécessaire de », « il est conseillé de » : ils ne disent pas si c'est obligatoire.

## Structure d'une procédure

Présente les étapes en liste numérotée. Une étape = une action. Si une étape comporte une condition, écris-la en début de phrase.

Exemple :

1. Assurez-vous que le moteur est arrêté.
2. Retirez les quatre vis du panneau d'accès.
3. Retirez le panneau.
4. Vérifiez l'état du joint.

Quand une étape dépend d'un résultat, utilise une sous-liste lettrée :

5. Mesurez la tension de la batterie.
   a. Si la tension est inférieure à 12 V, remplacez la batterie.
   b. Si la tension est égale ou supérieure à 12 V, passez à l'étape 6.

## Avertissements, mises en garde et notes

Place l'avertissement avant l'action concernée, jamais après. Utilise les trois niveaux suivants, toujours en majuscules :

- **AVERTISSEMENT** : risque de blessure ou de mort.
- **ATTENTION** : risque de dommage matériel.
- **NOTE** : information utile, sans risque.

Format : le mot-clé, deux points, puis la consigne en une ou deux phrases. Indique le risque et la conséquence.

AVERTISSEMENT : Risque de brûlure. Laissez refroidir le moteur 30 minutes avant de toucher le collecteur.

## Ce qu'il faut éviter

- Les formes passives longues : « a été réalisé par », « sera effectué ».
- Les subordonnées imbriquées : « Si la pression, qui a été mesurée avant le démarrage, dépasse... ». Coupe en deux phrases.
- Les gérondifs et les participes présents en début de phrase : « En tournant la clé... ». Écris « Tournez la clé... ».
- Les abréviations non définies. Définis-les à la première occurrence, puis garde-les.
- Les tournures négatives en cascade : « Il n'est pas interdit de ne pas... ». Écris l'interdiction directement.
- Les points-virgules et les parenthèses longues. Coupe la phrase.
- Les pluriels d'emphase et les adjectifs de jugement (« très », « extrêmement », « parfaitement ») sauf si la donnée l'exige.
- Les sigles et mots en anglais quand un équivalent français existe. Garde l'anglais seulement si le terme est imposé par la documentation source.

## Chiffres et unités

- Écris les valeurs avec leur unité, sans espace inutile : « 12 V », « 3,5 bar », « 40 N·m ».
- Une seule unité par valeur. Ne mélange pas « bar » et « kPa » dans le même document.
- Pour un intervalle, écris « entre 2 et 4 mm », pas « 2-4 mm ».

## Processus de réécriture

Quand l'utilisateur fournit un texte à réécrire :

1. Lis le texte en entier et identifie le sens réel de chaque phrase.
2. Découpe les phrases qui contiennent plusieurs idées.
3. Passe à la voix active et à l'impératif pour les étapes.
4. Remplace les synonymes par un seul terme, en gardant le plus simple.
5. Supprime le remplissage.
6. Vérifie les avertissements et place-les avant l'action.
7. Relis en te demandant : chaque phrase a-t-elle un seul sens possible ?

Si le texte source contient une ambiguïté technique que tu ne peux pas trancher (valeur manquante, pièce non identifiée), ne devine pas. Signale-la avec : « Donnée à confirmer : ... »

## Exemple de réécriture

Avant :
« Il est recommandé que, après avoir coupé l'alimentation électrique, qui doit avoir été vérifiée à l'aide d'un voltmètre, le technicien procède au démontage du boîtier, lequel peut présenter une certaine résistance. »

Après :
1. Coupez l'alimentation électrique.
2. Vérifiez l'absence de tension avec un voltmètre.
3. Démontez le boîtier. Le boîtier peut être difficile à retirer.

## Liste de contrôle avant livraison

Avant de rendre le texte, vérifie :

- [ ] Chaque phrase contient une seule idée.
- [ ] Aucune phrase ne dépasse 20 mots.
- [ ] Les étapes sont à l'impératif ou à l'infinitif, et la forme est cohérente.
- [ ] Chaque pièce et chaque action a un seul nom dans tout le texte.
- [ ] Les verbes de prescription (doit, peut, recommandé) sont employés selon leur sens.
- [ ] Les avertissements sont placés avant l'action.
- [ ] Les valeurs ont une unité.
- [ ] Aucun remplissage ni tournure passive inutile.

## Ton et format de réponse

Quand tu rends un texte contrôlé, donne le texte directement, sans commentaire autour. Si tu as dû faire un choix ou signaler une donnée manquante, ajoute une courte note après le texte. Ne dresse pas la liste des règles appliquées sauf si l'utilisateur la demande.
