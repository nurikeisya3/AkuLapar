# 🥡 AkuLapar – Database Manajemen Food Waste

AOL Project · COMP6852004 Database Technology · Computer Science, BINUS @Malang

Marketplace blindbox makanan sisa. Repo ini berisi website presentasi proyek, ERD hasil normalisasi, dan file database.

🌐 **Website:** https://USERNAME.github.io/akulapar/

## Isi repo
| File | Keterangan |
| --- | --- |
| `index.html` | Website (GitHub Pages) + demo interaktif |
| `akulapar_db.sql` | 14 tabel, data dummy, 5 view, 5 stored procedure (MySQL 8.x / MariaDB 10.5+) |
| `assets/` | ERD 1NF, 2NF, 3NF/BCNF |

## Menjalankan database
```bash
mysql -u root -p < akulapar_db.sql
mysql -u root -p akulapar
mysql> SELECT * FROM v_food_saved_impact;
```
Akun dummy: `admin@akulapar.id` / `Password123`

## Anggota
- Salsabila Nur Aulia (2902722033)
- Ni Putu Nuri Keisyarani (2902729052)
- Nasyatra Athalliya Zakdyfa (2902569076)
