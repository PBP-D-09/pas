# SustainaBowl Mobile

## Latar Belakang

Gaya hidup masyarakat perkotaan yang makin padat membuat banyak orang kesulitan menjaga konsistensi pola makan sehat. Layanan pengantaran makanan sering kali menjadi pilihan utama pengguna, tetapi membawa dampak buruk, yaitu penumpukan sampah plastik sekali pakai dan tingginya jejak karbon dari pengiriman individual yang tidak efisien. Di sisi lain, pembeli sering bingung memastikan dari mana asal bahan makanan yang mereka konsumsi.

SustainaBowl hadir sebagai platform healthy meal ordering platform yang mengintegrasikan sustainability pada setiap transaksi. Pengguna tidak hanya memesan makanan, tetapi juga memerhatikan paket bekal sehat yang dipersonalisasi sesuai kebutuhan diet mereka dan kesehatan lingkungan.

### Manfaat SustainaBowl

- Membantu masyarakat menjaga asupan gizi harian secara terencana tanpa perlu pusing memikirkan menu setiap hari atau takut kebablasan mengonsumsi junk food.
- Menghentikan penggunaan kemasan sekali pakai dengan menyediakan opsi wadah ramah lingkungan berupa reusable container atau compostable box.

## Identitas Anggota

- Joachim Susatiyo (2506602694)
- Muhammad Zaky Robbani (2506597712)
- I Komang Arka Darma Laksana (2506656791)
- Awiddy Munaya Rajanadoli (2506622872)
- Anantha Kamal Eirian (2506656425)

## Modul Aplikasi

Modul yang diimplementasikan pada aplikasi mobile beserta pembagian kerja per
anggota (mengikuti pembagian modul di Proyek Tengah Semester):

| Modul    | Anggota                      |
| -------- | ---------------------------- |
| Accounts | Joachim Susatiyo             |
| Catalog  | Muhammad Zaky Robbani        |
| Orders   | Anantha Kamal Eirian         |
| Map      | Awiddy Munaya Rajanadoli     |
| Reviews  | I Komang Arka Darma Laksana  |


## Pengguna

### Customer

Customer dapat mengelola akun dan preferensi diet, melihat rekomendasi makanan, mencari menu sehat, melakukan pemesanan, memilih kemasan ramah lingkungan, menyimpan alamat pengiriman, dan memberikan review.

### Tenant

Tenant dapat mengelola katalog makanan, memproses pesanan, mengatur lokasi usaha, serta memantau review pelanggan.

## Integrasi Data

Aplikasi Flutter akan menjadi client mobile untuk data yang tetap tersimpan pada situs web Django Sustainabowl. Setiap module akan memiliki data source yang memanggil web service Django REST Framework, kemudian repository mengubah respons JSON menjadi model dan entity yang digunakan oleh presentation layer.

```text
Flutter presentation
        ↓
Provider / ChangeNotifier
        ↓
Use case dan repository
        ↓
Django REST Framework API pada project web
        ↓
Database Sustainabowl
```

Aplikasi mobile tidak menggunakan data statis sebagai sumber data utama. Autentikasi memakai DRF Token Authentication: endpoint login/register mengembalikan `token`, dipakai lewat header `Authorization: Token <key>` di setiap requestnya.

Endpoint Django REST Framework modul **Accounts**:

| Endpoint                               | Method           | Akses              |
| -------------------------------------- | ---------------- | ------------------ |
| `/api/v1/accounts/register/`           | POST             | Publik             |
| `/api/v1/accounts/register/tenant/`    | POST             | Publik             |
| `/api/v1/accounts/login/`              | POST             | Publik             |
| `/api/v1/accounts/logout/`             | POST             | Login              |
| `/api/v1/accounts/me/`                 | GET              | Login              |
| `/api/v1/accounts/profile/`            | GET/PATCH/PUT    | Pelanggan          |
| `/api/v1/accounts/profile/photo/`      | POST             | Pelanggan          |
| `/api/v1/accounts/diets/`              | GET              | Pelanggan          |
| `/api/v1/accounts/diets/toggle/`       | POST             | Pelanggan          |
| `/api/v1/accounts/allergies/`          | GET/POST         | Pelanggan          |
| `/api/v1/accounts/allergies/<id>/`     | DELETE           | Pelanggan          |
| `/api/v1/accounts/eco-points/`         | GET              | Pelanggan          |
| `/api/v1/accounts/eco-points/history/` | GET              | Pelanggan          |
| `/api/v1/accounts/eco-points/reset/`   | POST             | Pelanggan          |
| `/api/v1/accounts/diet-activities/`    | GET              | Pelanggan          |
| `/api/v1/accounts/recommendations/`    | GET              | Pelanggan          |
| `/api/v1/accounts/tenant/`             | GET/PATCH/PUT    | Tenant             |
| `/api/v1/accounts/tenant/photo/`       | POST             | Tenant             |
| `/api/v1/accounts/admin/insights/`     | GET              | Staff              |

Endpoint Django REST Framework modul **Catalog**:

| Endpoint                                             | Method           | Akses              |
| ---------------------------------------------------- | ---------------- | ------------------ |
| `/api/v1/catalog/tenant-cuisine/`                    | GET              | Publik             |
| `/api/v1/catalog/allergen-ingredient/`	           | GET              | Publik             |
| `/api/v1/catalog/tenants/<id>/menu-item/`            | GET              | Login              |
| `/api/v1/catalog/tenants/<id>/menu-item/<id>/`       | GET              | Login              |
| `/api/v1/catalog/tenants/<id>/menu-category/`        | GET              | Login              |
| `/api/v1/catalog/tenants/<id>/menu-category/<id>/`   | GET              | Login              |
| `/api/v1/catalog/tenants/menu-item/save/`            | POST             | Tenant             |
| `/api/v1/catalog/tenants/menu-item/<id>/save/`       | PATCH            | Tenant             |
| `/api/v1/catalog/tenants/menu-item/<id>/delete/`     | DELETE           | Tenant             |
| `/api/v1/catalog/tenants/menu-category/save/`        | POST             | Tenant             |
| `/api/v1/catalog/tenants/menu-category/<id>/save/`   | PATCH            | Tenant             |
| `/api/v1/catalog/tenants/menu-category/<id>/delete/` | DELETE           | Tenant             |

Endpoint Django REST Framework modul **Map** (alamat pengiriman dan lokasi tenan):

| Endpoint                                | Method                  | Akses     |
| --------------------------------------- | ----------------------- | --------- |
| `/api/v1/map/tenants/`                  | GET                     | Publik    |
| `/api/v1/map/tenants/filters/`          | GET                     | Publik    |
| `/api/v1/map/search/?q=`                | GET                     | Login     |
| `/api/v1/map/reverse/?lat=&lng=`        | GET                     | Login     |
| `/api/v1/map/addresses/`                | GET/POST                | Login     |
| `/api/v1/map/addresses/<id>/`           | GET/PATCH/PUT/DELETE    | Pemilik   |
| `/api/v1/map/addresses/<id>/default/`   | POST                    | Pemilik   |
| `/api/v1/map/tenant/location/`          | GET/PUT/PATCH/DELETE    | Tenant    |

Catatan modul Map:

- `tenants/` menerima filter `q`, `city`, `category`, `open_now`, `radius` (1/3/5/10 km), serta `lat` dan `lng` sebagai titik pusat jarak. Nomor telepon tenan hanya ikut dikirim jika request membawa token.
- `search/` dan `reverse/` meneruskan pencarian ke OpenStreetMap Nominatim lewat server Django (cache 24 jam), jadi aplikasi mobile tidak memanggil Nominatim secara langsung.
- Alamat milik pengguna lain dibalas `404`. Alamat pertama otomatis menjadi alamat utama, dan hanya ada satu alamat utama per akun.
- Koordinat dikirim dan diterima sebagai angka, lalu dibulatkan ke 6 angka desimal.

Endpoint Django REST Framework modul **Reviews**:

| Endpoint | Method | Akses |
| --- | --- | --- |
| `/api/v1/reviews/menus/` | GET | Publik |
| `/api/v1/reviews/menus/<uuid>/` | GET | Publik |
| `/api/v1/reviews/menus/<uuid>/` | POST | Pelanggan |
| `/api/v1/reviews/<id>/` | GET | Publik |
| `/api/v1/reviews/<id>/` | PATCH | Pelanggan pemilik review |
| `/api/v1/reviews/<id>/` | DELETE | Pemilik review |
| `/api/v1/reviews/<id>/helpful/` | POST | Pengguna yang login |

Endpoint Django REST Framework modul **Orders** (keranjang, checkout, dan riwayat pesanan):

| Endpoint                                  | Method        | Akses     |
| ----------------------------------------- | ------------- | --------- |
| `/api/v1/orders/`                         | GET           | Pelanggan |
| `/api/v1/orders/<uuid>/`                  | GET           | Pemilik   |
| `/api/v1/orders/<uuid>/cancel/`           | POST          | Pemilik   |
| `/api/v1/orders/<uuid>/note/`             | PATCH         | Pemilik   |
| `/api/v1/orders/<uuid>/reorder/`          | POST          | Pemilik   |
| `/api/v1/orders/cart/`                    | GET           | Pelanggan |
| `/api/v1/orders/cart/items/`              | POST          | Pelanggan |
| `/api/v1/orders/cart/items/<uuid>/`       | PATCH/DELETE  | Pemilik   |
| `/api/v1/orders/checkout/`                | GET/POST      | Pelanggan |

Catatan modul Orders:

- `GET /api/v1/orders/` menerima filter `status` (`pending`, `processing`, `on_the_way`, `delivered`, `cancelled`) dan `date_range` (`today`, `7_days`, `30_days`, atau `custom` dengan `start_date`/`end_date` berformat `YYYY-MM-DD`). Respons juga berisi `status_counts` dan jumlah wadah reusable yang belum dikembalikan.
- `GET checkout/` mengembalikan isi keranjang, alamat tersimpan (dari modul Map) beserta ongkir dan estimasi waktu, serta pilihan kemasan. Reusable container otomatis `disabled` jika stok wadah salah satu tenan habis. `POST checkout/` menerima `address_id`, `packaging_type`, dan `delivery_notes`, lalu membalas pesanan baru dengan status `201`.
- Harga, ongkir, biaya kemasan, dan Eco Points selalu dihitung ulang di server. Aplikasi mobile tidak pernah mengirim angka harga.
- Pesanan hanya bisa dibatalkan dan catatannya hanya bisa diubah selama statusnya `pending`. Pesanan, item keranjang, dan alamat milik pengguna lain dibalas `404`, dan akun tenan dibalas `403`.

## Pembagian Tugas

### Accounts (Joachim Susatiyo)

Accounts menyediakan pendaftaran dan login pelanggan dan tenant, edit profil,
dan unggah foto. Pelanggan juga dapat mengelola diet dan alergi, melihat
rekomendasi menu, serta melihat dan mereset Eco Points. Token DRF tersimpan
di penyimpanan aman perangkat. Semua data profil dan aktivitas berasal dari
`/api/v1/accounts/` di Django.

### Catalog (Muhammad Zaky Robbani)

Modul Catalog menampilkan restoran tenan yang terdaftar dan menampilkan menu item dari setiap tenan

- **katalog tenan**: menampilkan semua tenan yang terdaftar sebagai sebuah card dengan photo restaurant, review, dan berbagai kategori kuliner yang disediakan.
- **katalog menu tenan**: menampilkan semua menu yang telah dibuat oleh tenan yang dapat diorder dengan mengeklik card menu tersebut. memerlukan login untuk mengakses
- **management item menu dan category**: untuk setiap tenan yang mengakses halaman katalog menunya masing-masing, terdapat opsi untuk berpindah halaman untuk mengurus pembuatan menu baru dan kategori baru per tenan
- **integrasi**: data tenan berasal dari endpoint `/api/v1/catalog`.

### Orders (Anantha Kamal Eirian)

Modul Orders menangani keranjang belanja, checkout dengan kemasan ramah lingkungan, dan riwayat pesanan pelanggan, sama seperti halaman Orders di web.

- **Keranjang**: melihat isi keranjang, mengubah jumlah item dengan stepper, dan menghapus item.
- **Checkout**: memilih alamat pengiriman tersimpan (beserta ongkir dan estimasi waktu), memilih reusable container atau compostable box (beserta biaya dan Eco Points), serta menulis catatan pengiriman. Setelah pesanan dibuat, aplikasi menampilkan halaman konfirmasi.
- **Riwayat pesanan (My orders)**: daftar pesanan dengan filter status dan rentang tanggal, pengingat pengembalian wadah reusable, pembatalan pesanan `pending`, pengubahan catatan pengiriman, pesan ulang (Order again), serta tombol Review yang membuka tab Reviews (rute `AppRoutes.menuReviews`) untuk menu dari pesanan yang sudah `delivered`.
- **Login**: tab Orders hanya untuk pelanggan. Status login dibaca dari `AccountsProvider`, dan setiap request membawa token sesi Accounts. Tamu diarahkan ke tab Accounts, sedangkan akun tenant mendapat pesan bahwa pemesanan khusus pelanggan.
- **Tambah ke keranjang dari Catalog**: `OrdersRepository` dipasang sebagai provider di `app.dart`, sehingga halaman menu cukup memanggil `showAddToCartDialog(context, menuItemId: ..., menuName: ..., price: ...)` dari `lib/features/orders/presentation/widgets/add_to_cart_dialog.dart` untuk menampilkan dialog konfirmasi jumlah.
- **Struktur**: `lib/features/orders/` mengikuti Clean Architecture (`data`, `domain`, `presentation`). Tes ada di `test/features/orders/`.

### Map (Awiddy Munaya Rajanadoli)

Modul Map menampilkan lokasi tenan pada peta OpenStreetMap (`flutter_map`) dan mengelola alamat pengiriman serta lokasi usaha. Semua data berasal dari endpoint `/api/v1/map/` pada web Django.

- **Peta tenan (publik, tab Map)**: pin lokasi tenan di peta dan daftar kartu tenan dengan status buka/tutup, kategori, jam operasional, dan jarak. Ketuk pin atau kartu untuk melihat detail beserta lingkaran radius pengiriman. Pencarian nama/area dan filter kota, kategori, radius (1/3/5/10 km), serta "buka sekarang". Nomor telepon tenan hanya tampil untuk pengguna yang sudah login.
- **Alamat pengiriman (pelanggan, tombol "Alamat saya")**: daftar alamat tersimpan, tambah dan ubah alamat dengan menaruh pin di peta atau mencari alamat (Nominatim lewat Django), lalu kolom alamat terisi otomatis. Pelanggan dapat menghapus alamat dengan konfirmasi dan memilih alamat utama. Di peta, chip "Dekat <label alamat utama>" mengurutkan tenan dari alamat utama.
- **Lokasi usaha (tenant, tombol "Lokasi usaha")**: tenant menaruh pin lokasi usaha, mengisi alamat, kota, kategori, jam buka/tutup, dan radius pengiriman (0,5–50 km), lalu bisa menghapus lokasi dari peta.
- **Validasi**: isian wajib tidak boleh kosong atau hanya spasi, panjang maksimal mengikuti model Django, nomor telepon minimal 8 angka, titik peta wajib dipilih, dan radius dibatasi 0,5–50 km. Error dari server ditampilkan di kolom yang bersangkutan.
- **Struktur**: `lib/features/map/` mengikuti Clean Architecture (`data`, `domain`, `presentation`). Rute: `/map`, `/map/addresses`, `/map/addresses/new`, `/map/addresses/<id>/edit`, dan `/map/tenant-location`. Tes ada di `test/features/map/`.

### Reviews (I Komang Arka Darma Laksana)

Reviews menampilkan ulasan per menu, ringkasan rating rasa dan kemasan, serta
filter dan paginasi. Pelanggan dapat menulis dan mengedit ulasan dengan foto
opsional. Pemilik dapat menghapus ulasannya dan pengguna yang login dapat
menandai ulasan sebagai membantu.

Tab Reviews mengambil UUID dari menu Django. Catalog dapat membuka ulasan
melalui rute bernama `AppRoutes.menuReviews` dengan parameter `menuUuid`.
Data berasal dari DRF dan aksi terautentikasi memakai token Accounts.

## Menjalankan Project

Pastikan `devenv` tersedia, lalu jalankan:

```bash
devenv shell
flutter pub get
flutter run
```

Untuk menjalankan pemeriksaan kode:

```bash
devenv shell flutter analyze
devenv shell flutter test
```

Environment Flutter dan Android didefinisikan pada `devenv.nix`.

Untuk menguji integrasi pada emulator Android, jalankan Django di port 8000
dengan `10.0.2.2` di `ALLOWED_HOSTS`, lalu jalankan
`flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000`.

## Links

* [Figma](https://www.figma.com/design/jlTevWxK0uS15Kw4UGy6iW/SustainaBowl-Modules?m=auto&t=5ZTaJof03b5cdPk5-1)

## AI Disclosure

Kelompok kami menggunakan asisten AI, baik itu coding agents ataupun web chabot biasa. Penggunaan AI digunakan sejak tahap desain dari Figma menjadi sebuah aplikasi mobile. AI digunakan untuk membuat framework template aplikasi (clean architecture) yang kemudian dikembangkan lebih lanjut.

Dalam tahap pengembangan, AI membantu menghasilkan dan mengiterasi kode dalam pembuatan aplikasi khususnya dalam implementasi Django REST Framework, modular clean architecture, API architecture, dan widget development. Sebagian kode implementasi menggunakan atau mengadaptasi kode yang digenerasi oleh AI.

Keputusan dalam menggunakan kode yang digenerasi AI berada pada setiap anggota kelompok. Kami bertanggung jawab memahami kode yang digunakan, memeriksa kesesuaian dengan requirements modul, melakukan testing yang sepadan, serta memperbaiki masalah yang ditemukan selama proses development.
