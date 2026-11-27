# TP 4 - La médiathèque en production

**Durée** : un après-midi (environ 3 h 30)
**Socle obligatoire** : tickets MED-401 à MED-404 · **Bonus** : MED-405

## Le contexte

Quatrième et dernière semaine de mission. Le portail de la ville est en ligne, et
l'API de la médiathèque tourne en production. Inès a ajouté un endpoint `/metrics`
au format Prometheus.

Le chef de projet vous a laissé ce message :

> La semaine dernière, c'est Nadia qui nous a dit que la recherche ramait. Je ne veux
> plus que ce soit l'accueil qui découvre les problèmes. Je veux voir l'état des tests
> et l'état de la production **avant** que quelqu'un se plaigne.

Deux sujets cet après-midi :

- le **reporting** : des rapports de tests lisibles, et leur évolution dans le temps ;
- le **monitoring** : l'API observée en direct, et une alerte quand elle se dégrade.

### Comment lire un ticket

Chaque ticket donne un **objectif** et des **critères d'acceptation**. Si vous bloquez
plus de 10 minutes, ouvrez les indices, un par un.

## Avant de commencer (15 min)

Même environnement qu'aux TP précédents (JDK 21, Git, JMeter du TP 3), plus trois
outils à **dézipper**, sans installation :

| Outil | Windows | Linux, macOS |
|---|---|---|
| [Allure 2.46.2](https://github.com/allure-framework/allure2/releases/tag/2.46.2) | `allure-2.46.2.zip` | le même zip |
| [Prometheus 3.16.0](https://github.com/prometheus/prometheus/releases/tag/v3.16.0) | `prometheus-3.16.0.windows-amd64.zip` | l'archive `.tar.gz` de votre système |
| [Grafana 13.3.1](https://grafana.com/grafana/download/13.3.1?edition=oss) | `grafana-13.3.1.windows-amd64.zip` | l'archive `.tar.gz` de votre système |

Le zip de Grafana pèse près de **500 Mo** : téléchargez-le **avant** la séance.

**Vous avez Docker ?** Vous pouvez lancer Prometheus et Grafana avec
[monitoring/docker-compose.yml](monitoring/docker-compose.yml) au lieu de les
dézipper. Les fichiers de configuration sont les mêmes. Allure se dézippe dans tous
les cas.

Ensuite, comme d'habitude : **forkez** ce dépôt, clonez **votre fork**, activez les
workflows dans l'onglet **Actions**. Une branche par ticket, une Pull Request vers le
`main` de votre fork.

## MED-401 - Un rapport de tests lisible · 30 min

**Objectif** : produire un rapport Allure où l'on voit, règle métier par règle
métier, ce qui est testé et ce qui casse.

**Étape 1 : brancher Allure.** Ajoutez la dépendance de test
`io.qameta.allure:allure-junit5` (version `2.35.5`) dans le `pom.xml`, et cette
configuration au plugin `maven-surefire-plugin` :

```xml
<systemPropertyVariables>
    <allure.results.directory>${project.build.directory}/allure-results</allure.results.directory>
</systemPropertyVariables>
```

Lancez les tests, puis générez et ouvrez le rapport :

**Windows (PowerShell)**

```powershell
.\mvnw.cmd clean test
C:\outils\allure-2.46.2\bin\allure.bat serve target\allure-results
```

**Linux, macOS, Git Bash**

```bash
./mvnw clean test
~/outils/allure-2.46.2/bin/allure serve target/allure-results
```

**Étape 2 : organiser le rapport.** Pour l'instant, le rapport range les tests par
classe Java. Un responsable, ou Nadia, veut plutôt savoir : « la règle R1 des
réservations est-elle testée ? Est-ce qu'elle passe ? ». Allure range les tests selon
des annotations que vous posez sur les classes et les méthodes de test, sur trois
niveaux :

| Annotation | Niveau | Exemple |
|---|---|---|
| `@Epic` | le domaine | `@Epic("Réservations")` |
| `@Feature` | une fonctionnalité du domaine | `@Feature("Calcul des pénalités")` |
| `@Story` | une règle précise | `@Story("R1")` |
| `@Severity` | la gravité si le test casse | `@Severity(SeverityLevel.CRITICAL)` |

Ce qu'il faut faire :

1. Sur chacune des 6 classes de test de `src/test/java`, ajoutez un `@Epic` (le
   domaine : emprunts, pénalités, relances, catalogue, réservations). Sauf pour les
   réservations, ajoutez aussi un `@Feature`.
2. Dans `ServiceReservationTest`, chaque test est précédé d'un commentaire qui cite sa
   règle, par exemple `// R1`. Remplacez ce commentaire par `@Story("R1")`. Un test qui
   vérifie deux règles reçoit deux `@Story`. Les tests d'une « zone floue » vont avec
   la règle qu'ils précisent : relisez
   [docs/SPEC_RESERVATION.md](docs/SPEC_RESERVATION.md).
3. Ajoutez un `@Severity` aux tests de réservation : `CRITICAL` pour les règles dont la
   violation gêne un usager (par exemple R1), `NORMAL` pour les autres.

Un exemple, pour une classe et un test :

```java
import io.qameta.allure.Epic;
import io.qameta.allure.Severity;
import io.qameta.allure.SeverityLevel;
import io.qameta.allure.Story;

@Epic("Réservations")
class ServiceReservationTest {

    @Story("R1")
    @Severity(SeverityLevel.CRITICAL)
    @Test
    void un_document_emprunte_peut_etre_reserve_et_la_reservation_est_en_attente() {
```

Relancez `clean test`, puis `allure serve` comme à l'étape 1. Ouvrez l'onglet
**Behaviors** (ou **Comportements**) dans le menu de gauche : vous devez voir
l'arbre `Réservations` → `R1` … `R9`, et les autres domaines à côté.

**Étape 3 : le test qui ment.** Un test du projet échoue de temps en temps, et la CI
ne l'a jamais signalé. Vous allez le trouver avec Allure.

1. Lancez les tests **cinq fois de suite, sans `clean`**. Sans `clean`, le dossier
   `target/allure-results` n'est pas vidé : les résultats des cinq exécutions
   s'accumulent, et Allure peut les comparer.

   **Windows (PowerShell)**

   ```powershell
   1..5 | ForEach-Object { .\mvnw.cmd test }
   ```

   **Linux, macOS, Git Bash**

   ```bash
   for i in 1 2 3 4 5; do ./mvnw test; done
   ```

2. Ouvrez le rapport (`allure serve`, comme à l'étape 1). Tous les tests ont des
   tentatives : ce sont vos cinq exécutions. Cherchez celui qui porte la marque
   **Status changed after retry** (en français : « L'état a changé après une nouvelle
   tentative ») : son résultat n'a pas été le même à chaque exécution. Cliquez dessus,
   puis sur son onglet **Retries** (ou **Tentatives**) : chaque exécution y figure,
   avec son résultat. Lisez le message de celle qui a échoué.

   Aucun test ne porte la marque ? Relancez encore trois ou quatre fois `test`, sans
   `clean`, puis rouvrez le rapport.
3. Ouvrez le test dans le code. Pourquoi passe-t-il parfois, et parfois pas ?
4. Pourquoi la CI était-elle verte malgré tout ? Regardez la configuration du plugin
   `maven-surefire-plugin` dans le `pom.xml`.
5. Corrigez **le test**, pour qu'il donne le même résultat à chaque exécution. Puis
   refaites les étapes 1 et 2 : plus aucun test ne doit avoir de relance.

**Critères d'acceptation**
- Dans l'onglet **Behaviors**, les tests de réservation sont rangés par règle, de R1 à
  R9, et les autres tests par domaine.
- Les tests qui protègent une règle critique (par exemple R1) ont une sévérité
  `CRITICAL`.
- Vous avez trouvé le test instable, expliqué pourquoi il l'est, et corrigé **le
  test**, pas le symptôme.
- Dans `NOTES.md` : comment Allure vous l'a montré, et pourquoi la CI était verte.

<details>
<summary>Indice 1</summary>

Dans le rapport, cherchez un test qui a des **Retries** (des relances). Qui a demandé à
Maven de relancer les tests en échec ? `git log -p -- pom.xml`.
</details>

<details>
<summary>Indice 2</summary>

Une donnée tirée au hasard dans un test : est-ce que ça « couvre plus de cas », ou
est-ce que ça en couvre un différent à chaque exécution ? JUnit sait lancer le même
test avec plusieurs valeurs : `@ParameterizedTest`.
</details>

**Question pour le débrief** : `rerunFailingTestsCount` a rendu la CI verte. Qu'a-t-il
caché ?

## MED-402 - Un historique entre deux runs · 35 min

**Objectif** : à chaque push sur `main`, la CI publie le rapport Allure sur GitHub
Pages, avec ses courbes de tendance.

En local, le rapport Allure se garde d'un lancement à l'autre, dans `target/`. Dans la
CI, chaque job tourne sur une machine neuve, effacée à la fin : le rapport disparaît
avec elle. Vous allez le publier sur GitHub Pages, un petit site web gratuit attaché à
votre fork, puis faire en sorte que chaque nouveau rapport se souvienne des
précédents.

Le chemin des fichiers dans la CI :

```
tests-unitaires (Ubuntu)            rapport-allure
  ./mvnw test                         télécharge les résultats
  target/allure-results  ──artefact──▶ allure generate
                                       publie sur GitHub Pages
```

Un **artefact** sert à passer des fichiers d'un job à l'autre : chaque job a sa propre
machine.

**Étape 1 : activer GitHub Pages.** Dans **Settings → Pages** de votre fork, choisissez
**GitHub Actions** comme source.

**Étape 2 : garder les résultats des tests.** Dans `.github/workflows/ci.yml`, ajoutez
un step à la fin du job `tests-unitaires`, après « Tests unitaires ». Complétez les
`???` :

```yaml
      - name: Résultats Allure
        if: ${{ ??? }}
        uses: actions/upload-artifact@v7
        with:
          name: allure-results
          path: ???
```

Deux conditions dans le `if` : le step doit tourner **même si des tests ont échoué**
(c'est là qu'on a besoin du rapport), et **seulement sur Ubuntu**. La matrice lance
aussi les tests sous Windows : avec les deux résultats, chaque test apparaîtrait en
double. Les conditions se combinent avec `&&`, et l'OS du job courant est dans
`matrix.os`.

**Étape 3 : générer et publier le rapport.** Ajoutez un nouveau job à la fin du
fichier. Complétez les `???` :

```yaml
  rapport-allure:
    needs: ???
    # Même si des tests ont échoué, et seulement pour un push sur main
    if: ${{ !cancelled() && github.event_name == 'push' && github.ref == 'refs/heads/main' }}
    runs-on: ubuntu-latest
    permissions:
      pages: write
      id-token: write
    environment:
      name: github-pages
      url: ${{ steps.deploiement.outputs.page_url }}
    env:
      ALLURE_VERSION: 2.46.2
    steps:
      - uses: actions/setup-java@v6
        with:
          distribution: temurin
          java-version: '21'
      - name: Récupérer les résultats des tests
        uses: actions/download-artifact@v8
        with:
          name: ???
          path: allure-results
      - name: Configurer GitHub Pages
        id: pages
        uses: actions/configure-pages@v6
      - name: Installer Allure ${{ env.ALLURE_VERSION }}
        run: |
          curl -fsSL -o allure.zip https://github.com/allure-framework/allure2/releases/download/${ALLURE_VERSION}/allure-${ALLURE_VERSION}.zip
          unzip -q allure.zip
          echo "$PWD/allure-${ALLURE_VERSION}/bin" >> "$GITHUB_PATH"
      - name: Générer le rapport
        run: ???
      - uses: actions/upload-pages-artifact@v5
        with:
          path: allure-report
      - name: Publier sur GitHub Pages
        id: deploiement
        uses: actions/deploy-pages@v5
```

Pour le step « Générer le rapport » : la commande `allure generate`, comme en local,
qui lit le dossier `allure-results` et écrit le rapport dans `allure-report`.

Faites une Pull Request, puis mergez-la : le job `rapport-allure` ne tourne que sur un
push sur `main`. Dans l'onglet **Actions**, ouvrez le run de `main` : sous le job
`rapport-allure`, un lien mène à votre rapport publié. Gardez cette adresse.

**Étape 4 : la tendance.** Sur la page d'accueil du rapport, le graphique **Trend**
(« Tendance ») montre l'évolution des résultats d'un run à l'autre. Faites deux autres
pushs sur `main` (un petit changement dans `NOTES.md` suffit). Combien de points
le graphique a-t-il ? Pourquoi ?

Pour comprendre, revenez en local. Générez un rapport dans un dossier, au lieu de
l'ouvrir directement avec `serve`, et regardez ce que contient
`allure-report/history/`. Comme dans MED-401, donnez le chemin complet vers
`allure` (`allure.bat` sous Windows) :

```bash
allure generate target/allure-results -o allure-report --clean
```

Allure construit la tendance à partir d'un dossier `history/` qu'il trouve **dans les
résultats**, au moment du `allure generate`. Dans la CI, où se trouve le `history/` du
rapport précédent ? Ajoutez au job `rapport-allure` un step qui le récupère, et le
place au bon endroit, **avant** « Générer le rapport ». Le step « Configurer GitHub
Pages » donne l'adresse de votre site : `${{ steps.pages.outputs.base_url }}`.

Au tout premier run, il n'y a encore rien de publié : votre step ne doit pas faire
échouer le job dans ce cas.

**Critères d'acceptation**
- Le job `tests-unitaires` (Ubuntu) conserve les résultats Allure comme artefact,
  même si des tests échouent.
- Un job `rapport-allure` génère le rapport et le publie sur GitHub Pages, à chaque
  push sur `main`.
- Après **trois** pushs sur `main`, le graphique **Trend** de la page d'accueil du
  rapport montre trois points.
- Allure est installé dans une version précise.

<details>
<summary>Indice 1</summary>

Les actions officielles pour GitHub Pages : `actions/configure-pages`,
`actions/upload-pages-artifact`, `actions/deploy-pages`. Le job a besoin des
permissions `pages: write` et `id-token: write`, et de l'environnement `github-pages`.
</details>

<details>
<summary>Indice 2</summary>

Le runner est neuf à chaque run : il ne se souvient pas du rapport précédent. Mais le
rapport précédent est publié. Regardez ce qu'il y a dans son dossier `history/`, et
ce qu'Allure fait d'un dossier `history/` placé dans les résultats avant
`allure generate`.
</details>

**Question pour le débrief** : pourquoi une tendance est-elle plus utile qu'un rapport ?

## MED-403 - Observer l'API avec Prometheus · 40 min

**Objectif** : Prometheus collecte les métriques de l'API pendant un test de charge.
Vous en tirez le débit, le taux d'erreurs et le P95.

**Étape 1 : démarrer.** Démarrez l'API, comme au TP 3
(`java -jar target/mediatheque-api.jar`), et ouvrez http://localhost:8080/metrics :
c'est ce que Prometheus va lire. Prometheus ne vient pas chercher les métriques tout
seul : il faut lui dire où les lire, et à quel rythme. On appelle ça la **collecte**
(*scrape* en anglais).

Créez le fichier `monitoring/prometheus.yml`, et complétez les `???` :

```yaml
global:
  # Toutes les combien de secondes Prometheus vient lire les métriques
  scrape_interval: ???
  evaluation_interval: 5s

scrape_configs:
  # Le nom de ce que l'on surveille : c'est le nom de la cible dans Prometheus
  - job_name: ???
    # Le chemin des métriques sur l'API
    metrics_path: ???
    static_configs:
      # L'adresse de l'API, sans http:// : machine:port
      - targets: ['???']
```

Les critères d'acceptation attendent une cible nommée `mediatheque-api`, collectée
toutes les 5 secondes.

Lancez Prometheus depuis la racine du dépôt, dans un nouveau terminal (l'API tourne
dans le premier). Le nom du dossier dézippé dépend de votre système.

**Windows (PowerShell)**

```powershell
C:\outils\prometheus-3.16.0.windows-amd64\prometheus.exe --config.file=monitoring\prometheus.yml
```

**Linux, macOS, Git Bash**

```bash
~/outils/prometheus-3.16.0.linux-amd64/prometheus --config.file=monitoring/prometheus.yml
```

**Avec Docker** : Prometheus tourne dans un conteneur, et pour lui, `localhost` est le
conteneur lui-même, pas votre poste. Copiez votre fichier en
`monitoring/prometheus-docker.yml`, et remplacez `localhost` par
`host.docker.internal`. Faites-le **avant** de lancer
`docker compose -f monitoring/docker-compose.yml up -d` : si le fichier n'existe pas,
Docker crée un dossier vide à sa place, et Prometheus refuse de démarrer. Dans ce
cas, arrêtez les conteneurs (`docker compose -f monitoring/docker-compose.yml down`),
supprimez ce dossier, créez le fichier, et relancez.

Ouvrez http://localhost:9090, menu **Status → Target health** : la cible
`mediatheque-api` doit être `UP`. Si elle est `DOWN`, le message d'erreur à côté dit
pourquoi : l'API est-elle lancée ? Est-ce bien celle de ce TP, et pas une API du
TP 3 restée ouverte dans un autre terminal ? L'adresse est-elle la bonne ?

**Étape 2 : de la charge.** Le plan [perf/consultation.jmx](perf/consultation.jmx)
simule des usagers du portail qui consultent des fiches documents, pendant une durée
donnée :

```bash
jmeter -n -t perf/consultation.jmx -Jutilisateurs=20 -Jduree=120 -l resultats.jtl
```

**Étape 3 : interroger.** Dans http://localhost:9090, écrivez les requêtes PromQL du
débit (requêtes par seconde), du taux d'erreurs (statut 5xx), et du P95 des temps de
réponse.

**Critères d'acceptation**
- La cible `mediatheque-api` est `UP` dans Prometheus.
- Dans `NOTES.md` : vos trois requêtes PromQL, et les valeurs obtenues pendant la
  charge.
- Le nombre de séries des métriques `mediatheque_http_*` reste **stable** quand on
  relance la charge. Dans `NOTES.md` : ce nombre avant et après votre correction.

<details>
<summary>Indice 1</summary>

`rate(...[1m])` pour un débit, `sum by (...)` pour regrouper,
`histogram_quantile(0.95, ...)` sur les séries `_bucket` d'un histogramme.
</details>

<details>
<summary>Indice 2</summary>

Votre débit vous paraît beaucoup trop faible ? Comptez les séries :
`count({__name__=~"mediatheque_http.*"})`, et relancez la requête toutes les 10
secondes pendant la charge. Puis regardez **Status → TSDB status** : quelle étiquette a
le plus de valeurs différentes ?
</details>

<details>
<summary>Indice 3</summary>

Une étiquette Prometheus doit avoir un nombre **fini** et **petit** de valeurs. Un
identifiant de document n'en est pas une.
</details>

**Question pour le débrief** : pourquoi Prometheus souffre-t-il d'une étiquette qui
contient un identifiant ?

## MED-404 - Un tableau de bord et une alerte · 45 min

**Objectif** : un tableau de bord Grafana de l'API, versionné dans le dépôt, et une
alerte qui se déclenche quand la recherche ralentit.

**Étape 1 : démarrer Grafana.** La source de données Prometheus et le dossier des
tableaux de bord sont déjà décrits dans [monitoring/grafana](monitoring/grafana) :
Grafana les charge au démarrage.

**Windows (PowerShell)**, depuis la racine du dépôt :

```powershell
$env:PROMETHEUS_URL = "http://localhost:9090"
$env:GRAFANA_DASHBOARDS = "$PWD\monitoring\grafana\dashboards"
C:\outils\grafana-13.3.1\bin\grafana.exe server --homepath C:\outils\grafana-13.3.1 cfg:default.paths.provisioning="$PWD\monitoring\grafana\provisioning"
```

**Linux, macOS, Git Bash** :

```bash
PROMETHEUS_URL=http://localhost:9090 GRAFANA_DASHBOARDS=$PWD/monitoring/grafana/dashboards \
  ~/outils/grafana-13.3.1/bin/grafana server --homepath ~/outils/grafana-13.3.1 \
  cfg:default.paths.provisioning=$PWD/monitoring/grafana/provisioning
```

**Docker** : Grafana est déjà lancé par le `docker-compose.yml`.

Ouvrez http://localhost:3000 (`admin` / `admin`).

**Étape 2 : le tableau de bord.** Débit, taux d'erreurs et P95, par route. Puis
exportez-le en JSON dans `monitoring/grafana/dashboards/` : au prochain démarrage,
Grafana le recharge depuis le dépôt.

**Étape 3 : l'alerte.** Une règle d'alerte : le P95 de la recherche
(`/api/documents`) dépasse 300 ms pendant 1 minute. Exportez-la en YAML dans
`monitoring/grafana/provisioning/alerting/`.

**Étape 4 : la déclencher.** Rejouez la régression du TP 3 : sur une branche,
remettez `synchronized` sur `ajouter()` et `rechercherParTitre()` dans
`Catalogue.java`, et le calcul des titres sans accents à chaque recherche
(`git log -p -- src/main/java/fr/tilleuls/mediatheque/catalogue/Catalogue.java`
vous montre l'ancienne version). Reconstruisez le jar, redémarrez l'API, et lancez
la charge du TP 3 :

```bash
jmeter -n -t perf/recherche.jmx -Jutilisateurs=20 -Jiterations=300 -l resultats.jtl
```

**Critères d'acceptation**
- Le tableau de bord montre le débit, le taux d'erreurs et le P95 par route. Son JSON
  est dans le dépôt, et Grafana le charge au démarrage.
- La règle d'alerte est dans le dépôt, et Grafana la charge au démarrage.
- Vous avez vu l'alerte passer à l'état **Firing** pendant la régression, puis
  revenir à **Normal** une fois l'API corrigée redémarrée. Dans `NOTES.md` : une
  capture d'écran, ou les heures de passage.

<details>
<summary>Indice 1</summary>

Dans un panneau Grafana, la légende `{{route}}` (ou le nom de votre étiquette) affiche
une courbe par route. Pour exporter : bouton **Export** en haut à droite du tableau
de bord, **Export as code**, format JSON. Laissez désactivée l'option **Share dashboard
with another instance** : elle retire le lien vers la source de données, et le tableau
de bord rechargé depuis le dépôt n'afficherait plus rien.
</details>

<details>
<summary>Indice 2</summary>

Dans **Alerting → Alert rules**, une règle déjà créée s'exporte avec **More → Export**,
au format de provisioning YAML. Le fichier doit référencer la source de données par
son `uid` : `prometheus`.
</details>

**Question pour le débrief** : avec cette alerte en place, qui aurait découvert la
régression du TP 3 ? Et quand ?

## MED-405 (bonus) - La matrice de traçabilité · 25 min

**Objectif** : à chaque run, la CI produit un tableau « règle → tests → résultat »,
à partir des résultats Allure.

**Critères d'acceptation**
- Un step de la CI génère un fichier `TRACABILITE.md` : une ligne par règle de R1 à
  R9 (lues dans `docs/SPEC_RESERVATION.md`, pas recopiées à la main), avec le nombre
  de tests et leur résultat.
- Une règle sans aucun test apparaît clairement, avec un ❌.
- Le tableau est affiché dans le **résumé** du run (`$GITHUB_STEP_SUMMARY`).

<details>
<summary>Indice</summary>

Chaque fichier `*-result.json` d'Allure contient le statut du test et ses étiquettes
(`labels`), dont `story`. `jq` est installé sur les runners.
</details>

**Question pour le débrief** : qui lit cette matrice, et à quoi lui sert-elle ?

## Ce que vous rendez

- Le lien vers votre fork, avec le workflow final sur `main`, et le lien de votre
  rapport Allure publié.
- Un fichier `NOTES.md` à la racine : pour chaque ticket, 3 ou 4 lignes. Ce que
  vous avez trouvé, ce que vous avez changé, pourquoi, et les mesures demandées.
