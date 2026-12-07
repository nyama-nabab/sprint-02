# Matrice des droits — Sonagri (Sprint 2)

| Dossier | Propriétaire | Groupe | Droits | Justification | Testé le / Résultat |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `/srv/sonagri/public` | `root` | `users` | `2775` | Lecture pour tous, écriture pour le groupe | 07/12/2026 — OK (`test_guest` lit mais ne peut pas écrire) |
| `/srv/sonagri/dev` | `root` | `dev` | `2770` | Réservé aux développeurs (héritage SGID) | 07/12/2026 — OK (`test_dev` écrit en groupe `dev`, `test_guest` refusé) |
| `/srv/sonagri/admin` | `root` | `admin` | `2770` | Réservé aux administrateurs (héritage SGID) | 07/12/2026 — OK (`test_admin` lit/écrit, `test_dev` refusé) |
| `/srv/sonagri/direction` | `root` | `admin` | `2750` | Lecture seule pour admin, invisible aux autres | 07/12/2026 — OK (`test_admin` lit, écriture refusée) |
| `/root/mdp-initiaux.csv` | `root` | `root` | `600` | Root uniquement (mots de passe initiaux) | À vérifier lors de J3 |
| `/opt/sonagri/scripts` | `root` | `admin` | `2750` | Scripts non modifiables par les utilisateurs | 07/12/2026 — OK (`drwxr-s---`) |
