# CONTRIBUER
<sup>_[English version](#contributing) follows_</sup>

1. Créez votre _fork_ du référentiel, puis une branche à partir de `main`.
2. Faites un seul changement par branche, avec ses tests : le code RD-VBA va dans `backend/site`, et ses tests dans `backend/tests`.
3. Exécutez `./tools/Test-Backend.ps1` (voir le [README](README.fr.md#compiler-à-partir-des-sources)).
4. Ouvrez une _pull request_ vers `main`. L'intégration continue refait les mêmes vérifications.

**Un secret ne va jamais dans un _commit_, une _issue_ ou un journal.** Cela comprend les mots de passe, les jetons, les clés et les chaînes de connexion, même périmés. Si cela arrive, le supprimer ne suffit pas : dites-le par le [signalement privé](SECURITY.md), pour qu'il soit remplacé.

Ce qui manque à la plateforme se corrige dans [RDCore](https://github.com/rubberduck-vba/RDCore) ou [RDCore.Web](https://github.com/rubberduck-vba/RDCore.Web), et n'est pas contourné ici.

Le [code de conduite](https://github.com/rubberduck-vba/RDCore/blob/main/CODE_OF_CONDUCT.fr.md) de RDCore s'applique.

---

# CONTRIBUTING
<sup>_[Version française](#contribuer) ci-haut_</sup>

1. Fork the repository, then make a branch from `main`.
2. Make one change per branch, with its tests: RD-VBA code goes in `backend/site`, and its tests in `backend/tests`.
3. Run `./tools/Test-Backend.ps1` (see the [README](README.md#building-from-source)).
4. Open a pull request to `main`. Continuous integration runs the same checks.

**A secret never goes in a commit, an issue or a log.** That includes passwords, tokens, keys and connection strings, expired ones too. If it happens, deleting it is not enough: say so through [private reporting](SECURITY.md), so that it is replaced.

What the platform lacks is fixed in [RDCore](https://github.com/rubberduck-vba/RDCore) or [RDCore.Web](https://github.com/rubberduck-vba/RDCore.Web), and is not worked around here.

RDCore's [Code of Conduct](https://github.com/rubberduck-vba/RDCore/blob/main/CODE_OF_CONDUCT.md) applies.
