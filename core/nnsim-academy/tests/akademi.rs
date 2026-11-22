//! Sürüş Akademisi: seviye dosyaları, eğitim ve sınavın temel güvenceleri.

use nnsim_academy::{full_exam, list_levels, load_reward, load_setup_reward, Level, Trainer};
use std::path::PathBuf;
use std::sync::Arc;

fn content() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../../content")
}

#[test]
fn levels_load_in_order_and_setups_fit_budget() {
    let c = content();
    let ids = list_levels(&c);
    assert_eq!(ids.len(), 9, "8 seviye ve isteğe bağlı 'Ödülü Sen Yaz' bekleniyor: {ids:?}");
    for (k, id) in ids.iter().enumerate() {
        let lvl = Level::load(&c, id).unwrap_or_else(|e| panic!("{id}: {e}"));
        assert_eq!(lvl.def.number as usize, k + 1, "{id} numarası");
        lvl.check_setup(&lvl.def.garage).unwrap_or_else(|e| panic!("{id} garaj: {e}"));
        lvl.check_setup(&lvl.def.solution).unwrap_or_else(|e| panic!("{id} çözüm: {e}"));
        for file in [&lvl.def.garage.reward, &lvl.def.solution.reward] {
            load_reward(&c, &lvl, file).unwrap_or_else(|e| panic!("{id} ödül {file}: {e}"));
        }
        // Çözümün ödül kodu (kod düzeltme ve "Ödülü Sen Yaz" seviyelerinde) derlenmeli
        load_setup_reward(&c, &lvl, &lvl.def.solution).unwrap_or_else(|e| panic!("{id} çözümün ödül kodu: {e}"));
        for choice in &lvl.def.reward_choices {
            load_reward(&c, &lvl, &choice.file).unwrap_or_else(|e| panic!("{id} ödül kartı {}: {e}", choice.file));
        }
        assert_eq!(lvl.def.goals.texts.len(), 3, "{id}: üç yıldızın üç hedef metni");
    }
}

/// Küçük bir popülasyonla eğitici (testler hızlı kalsın)
fn small_trainer(id: &str, seed: u64) -> Trainer {
    let c = content();
    let lvl = Arc::new(Level::load(&c, id).unwrap());
    let mut setup = lvl.def.garage.clone();
    setup.population = 16;
    let program = load_reward(&c, &lvl, &setup.reward).unwrap();
    Trainer::new(lvl, setup, program, seed).unwrap()
}

#[test]
fn live_generation_matches_batch_generation() {
    // İzleme kipi (adım adım) ile Hızlı ileri (paralel) aynı nesli üretmeli: değişmeyen dünya
    // (1), her nesilde birkaç dünyada denenen yayalı seviye (5) ve tepkili yayalı final (8).
    for id in ["akademi_01", "akademi_05", "akademi_08"] {
        let mut a = small_trainer(id, 11);
        let mut b = small_trainer(id, 11);
        for _ in 0..2 {
            let sa = a.run_generation();
            let mut live = b.live();
            while !live.step(&b) {}
            let sb = b.finish_live(live);
            assert_eq!(sa.best_fitness.to_bits(), sb.best_fitness.to_bits(), "{id} nesil {}", sa.gen);
            assert_eq!(sa.laps, sb.laps, "{id}");
            assert_eq!(sa.ends, sb.ends, "{id}");
            assert_eq!(a.exam_genome(), b.exam_genome(), "{id}");
        }
    }
}

#[test]
fn training_is_deterministic_and_stars_are_cumulative() {
    let mut a = small_trainer("akademi_06", 3);
    let mut b = small_trainer("akademi_06", 3);
    for _ in 0..2 {
        a.run_generation();
        b.run_generation();
    }
    assert_eq!(a.exam_genome(), b.exam_genome());
    let ra = full_exam(&a.level, &a.setup, &a.mlp, a.exam_genome(), a.generation());
    let rb = full_exam(&b.level, &b.setup, &b.mlp, b.exam_genome(), b.generation());
    assert_eq!(ra.main.end, rb.main.end);
    assert_eq!(ra.stars, rb.stars);
    // Yıldızlar sırayla kazanılır
    for r in [&ra, &rb] {
        assert!(!r.stars[1] || r.stars[0]);
        assert!(!r.stars[2] || r.stars[1]);
        assert_eq!(r.star_count(), r.stars.iter().filter(|&&s| s).count() as u32);
    }
}

#[test]
fn first_level_solution_earns_a_star_within_budget() {
    // Kalibrasyonun duman testi: 1. seviyenin çözüm kurulumu bütçe içinde en az bir yıldız alır.
    let c = content();
    let lvl = Arc::new(Level::load(&c, "akademi_01").unwrap());
    let setup = lvl.def.solution.clone();
    let program = load_reward(&c, &lvl, &setup.reward).unwrap();
    let mut t = Trainer::new(lvl.clone(), setup, program, 1).unwrap();
    let mut stars = 0;
    for _ in 0..lvl.def.limits.generations {
        t.run_generation();
        stars = stars.max(full_exam(&lvl, &t.setup, &t.mlp, t.exam_genome(), t.generation()).star_count());
        if stars >= 2 {
            break;
        }
    }
    assert!(stars >= 1, "çözüm kurulumu yıldız alamadı");
}

#[test]
fn hints_can_depend_on_whether_the_setup_has_a_camera() {
    // 6. seviye: kamerasız araba çarparsa "kamera ekle", kameralı araba çarparsa "popülasyonu büyüt"
    let lvl = Level::load(&content(), "akademi_06").unwrap();
    let d = &lvl.def;
    let (no_cam, cam) = (&d.garage, &d.solution);
    assert!(no_cam.camera.is_none() && cam.camera.is_some());
    for when in ["pedestrian", "wall"] {
        let shown = |s| d.hints.iter().filter(|h| h.applies(when, s)).map(|h| h.text.as_str()).collect::<Vec<_>>();
        let (a, b) = (shown(no_cam), shown(cam));
        assert_eq!((a.len(), b.len()), (1, 1), "{when}: her kurulumda tek ipucu");
        assert!(a[0].contains("kamera ekle"), "{when} kamerasız: {}", a[0]);
        assert!(b[0].contains("Popülasyonu büyüt"), "{when} kameralı: {}", b[0]);
    }
    // Koşulsuz ipuçları iki kurulumda da görünür
    assert!(d.hints.iter().any(|h| h.applies("stuck", no_cam)) && d.hints.iter().any(|h| h.applies("stuck", cam)));
}
