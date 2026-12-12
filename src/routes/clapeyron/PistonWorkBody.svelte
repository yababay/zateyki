<script>
	import { onMount } from 'svelte';
	import '#lib/styles/widget.scss';

	let step = $state(1); // 1: без раб. тела | 2: впрыск воды/пара | 3: дырка при 600 K | 4: заглушка при 600 K
	let progress = $state(0); // 0..1 для плавного подъёма поршня в шаге 2
	let tick = $state(0);

	onMount(() => {
		let raf;
		let last = performance.now();

		const loop = (now) => {
			const dt = Math.min(0.05, (now - last) / 1000);
			last = now;
			tick += dt;

			if (step === 2) {
				progress = Math.min(1, progress + dt * 0.65);
			}
			raf = requestAnimationFrame(loop);
		};

		raf = requestAnimationFrame(loop);
		return () => cancelAnimationFrame(raf);
	});

	const selectStep = (n) => {
		step = n;
		if (n === 2) {
			progress = 0;
		}
	};

	// Плавная кривая подъёма поршня (easeOutCubic)
	const eased = $derived(1 - Math.pow(1 - progress, 3));

	// Координата Y нижней кромки поршня (дно цилиндра y = 230, верхний упор y = 96)
	const pistonY = $derived.by(() => {
		if (step === 1) return 228;
		if (step === 2) return 228 - eased * 116; // поднимается до y = 112
		return 134; // зафиксирован в приподнятом положении (шаги 3 и 4)
	});

	// Температуры внутри и снаружи (в Кельвинах)
	const tempIn = $derived(step === 1 ? 520 : step === 2 ? Math.round(373 + eased * 147) : 600);
	const tempOut = $derived(step === 3 || step === 4 ? 600 : 293);

	// Параметры молекул (8 частиц внутри, 6 частиц снаружи над поршнем)
	const innerSeeds = [
		{ bx: 0.16, by: 0.25, vx: 1.7, vy: 2.3 },
		{ bx: 0.34, by: 0.72, vx: -2.1, vy: 1.9 },
		{ bx: 0.52, by: 0.41, vx: 1.4, vy: -2.5 },
		{ bx: 0.71, by: 0.81, vx: -1.8, vy: -1.6 },
		{ bx: 0.85, by: 0.33, vx: -1.5, vy: 2.1 },
		{ bx: 0.24, by: 0.55, vx: 2.2, vy: -1.8 },
		{ bx: 0.63, by: 0.19, vx: -1.3, vy: 2.4 },
		{ bx: 0.45, by: 0.67, vx: 1.9, vy: -2.0 }
	];

	const outerSeeds = [
		{ bx: 0.18, by: 0.28, vx: 1.5, vy: 1.8 },
		{ bx: 0.42, by: 0.65, vx: -1.9, vy: 1.4 },
		{ bx: 0.78, by: 0.35, vx: -1.4, vy: -1.7 },
		{ bx: 0.28, by: 0.82, vx: 1.7, vy: -1.5 },
		{ bx: 0.68, by: 0.74, vx: -1.6, vy: 1.9 },
		{ bx: 0.53, by: 0.22, vx: 1.3, vy: -1.6 }
	];

	// Зеркальное отражение в отрезке [0, 1] для хаотичного движения молекул
	const bounce01 = (val) => {
		const m = ((val % 2) + 2) % 2;
		return m <= 1 ? m : 2 - m;
	};

	const innerMolecules = $derived.by(() => {
		if (step === 1) return [];
		const top = pistonY + 2;
		const bottom = 228;
		const h = Math.max(8, bottom - top);
		const speedScale = tempIn / 300;
		return innerSeeds.map((s) => {
			const nx = bounce01(s.bx + tick * s.vx * 0.45 * speedScale);
			const ny = bounce01(s.by + tick * s.vy * 0.45 * speedScale);
			return {
				x: 112 + nx * 96,
				y: top + 3 + ny * Math.max(2, h - 6)
			};
		});
	});

	const outerMolecules = $derived.by(() => {
		const top = 46;
		const bottom = pistonY - 18;
		const h = Math.max(12, bottom - top);
		const speedScale = tempOut / 300;
		return outerSeeds.map((s) => {
			const nx = bounce01(s.bx + tick * s.vx * 0.42 * speedScale);
			const ny = bounce01(s.by + tick * s.vy * 0.42 * speedScale);
			return {
				x: 112 + nx * 96,
				y: top + 3 + ny * Math.max(2, h - 6)
			};
		});
	});

	const stepInfo = $derived.by(() => {
		if (step === 1) {
			return {
				title: '1. Пустой цилиндр на огне',
				desc: 'Между дном и поршнем нет рабочего тела. Греть сам металл бесполезно: груз остаётся на месте.',
				forceNet: 'F_вверх ≈ F_вниз (движения нет)'
			};
		}
		if (step === 2) {
			return {
				title: '2. Впрыск воды (появилось рабочее тело)',
				desc: 'Вода превращается в горячий пар (520 K) и давит снизу сильнее, чем холодный воздух (293 K) сверху — поршень поднимает груз!',
				forceNet: 'P_внутри > P_снаружи → подъём груза!'
			};
		}
		if (step === 3) {
			return {
				title: '3. Отверстие в поршне, везде 600 K',
				desc: 'Сверху и снизу одинаково раскалённый газ (600 K), давления выровнялись через отверстие — поршень замер.',
				forceNet: '600 K снизу = 600 K сверху (равновесие)'
			};
		}
		return {
			title: '4. Заглушка закрыта, везде 600 K',
			desc: 'Дырка законопачена, молекулы по-прежнему летают как бешеные, но без перепада температур удары сверху и снизу равны.',
			forceNet: 'Нет перепада температур → нет работы'
		};
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				class:active={step === 1}
				onclick={() => selectStep(1)}
			>
				1. Без воды
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={step === 2}
				onclick={() => selectStep(2)}
			>
				2. Впрыск воды
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={step === 3}
				onclick={() => selectStep(3)}
			>
				3. Дырка (600 K)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={step === 4}
				onclick={() => selectStep(4)}
			>
				4. Заглушка (600 K)
			</button>
		</div>
	</div>

	<div class="z-widget-stage split-2">
		<!-- Левая панель: цилиндр, поршень, груз и молекулы -->
		<svg class="z-widget-svg" viewBox="0 0 320 275" aria-label="Опыт с цилиндром, поршнем и рабочим телом">
			<!-- Фон термостата 600 K на шагах 3 и 4 -->
			{#if step === 3 || step === 4}
				<rect
					x="68"
					y="34"
					width="184"
					height="208"
					rx="8"
					fill="rgba(239, 68, 68, 0.11)"
					stroke="var(--w-accent-err)"
					stroke-dasharray="4 3"
				/>
				<text x="160" y="26" text-anchor="middle" fill="#fca5a5" font-size="9.5" font-weight="600">
					Вся установка в печи: T_внутри = T_снаружи = 600 K
				</text>
			{:else}
				<text x="160" y="26" text-anchor="middle" fill="var(--w-accent-cold)" font-size="9.5">
					Снаружи комнатный воздух: T_снаружи = 293 K (20 °C)
				</text>
			{/if}

			<!-- Подсветка рабочего объёма под поршнем -->
			{#if step > 1}
				<rect
					x="106"
					y={pistonY}
					width="108"
					height={230 - pistonY}
					fill="rgba(239, 68, 68, 0.22)"
				/>
			{/if}

			<!-- Молекулы снаружи (над поршнем) -->
			{#each outerMolecules as m}
				<circle
					cx={m.x}
					cy={m.y}
					r="3"
					fill={tempOut > 400 ? 'var(--w-accent-err)' : 'var(--w-accent-cold)'}
					opacity="0.85"
				/>
			{/each}

			<!-- Молекулы рабочего тела внутри (под поршнем) -->
			{#each innerMolecules as m}
				<circle cx={m.x} cy={m.y} r="3.2" fill="var(--w-accent)" />
			{/each}

			<!-- Шток и поднимаемый груз -->
			<line
				x1="160"
				y1={pistonY - 14}
				x2="160"
				y2={pistonY - 56}
				stroke="var(--w-text-main)"
				stroke-width="4"
			/>
			<rect
				x="140"
				y={pistonY - 76}
				width="40"
				height="20"
				rx="3"
				fill="var(--w-accent)"
				stroke="var(--w-text-main)"
				stroke-width="1.2"
			/>
			<text
				x="160"
				y={pistonY - 63}
				text-anchor="middle"
				fill="#1a1714"
				font-size="9"
				font-weight="700"
			>
				ГРУЗ
			</text>

			<!-- Поршень (сплошной или с отверстием/заглушкой в центре) -->
			{#if step === 3}
				<!-- Левая и правая половины поршня + открытое отверстие -->
				<rect
					x="106"
					y={pistonY - 14}
					width="42"
					height="14"
					rx="2"
					fill="var(--w-text-muted)"
					stroke="var(--w-text-main)"
					stroke-width="1.2"
				/>
				<rect
					x="172"
					y={pistonY - 14}
					width="42"
					height="14"
					rx="2"
					fill="var(--w-text-muted)"
					stroke="var(--w-text-main)"
					stroke-width="1.2"
				/>
				<text x="224" y={pistonY - 4} fill="#fca5a5" font-size="9">
					← Отверстие
				</text>
			{:else if step === 4}
				<rect
					x="106"
					y={pistonY - 14}
					width="42"
					height="14"
					rx="2"
					fill="var(--w-text-muted)"
					stroke="var(--w-text-main)"
					stroke-width="1.2"
				/>
				<rect
					x="172"
					y={pistonY - 14}
					width="42"
					height="14"
					rx="2"
					fill="var(--w-text-muted)"
					stroke="var(--w-text-main)"
					stroke-width="1.2"
				/>
				<!-- Заглушка -->
				<rect
					x="148"
					y={pistonY - 16}
					width="24"
					height="16"
					rx="2"
					fill="var(--w-accent-err)"
					stroke="#fff"
					stroke-width="1.2"
				/>
				<text x="224" y={pistonY - 4} fill="var(--w-accent)" font-size="9">
					← Заглушка
				</text>
			{:else}
				<rect
					x="106"
					y={pistonY - 14}
					width="108"
					height="14"
					rx="2"
					fill="var(--w-text-muted)"
					stroke="var(--w-text-main)"
					stroke-width="1.2"
				/>
			{/if}

			<!-- Стенки цилиндра -->
			<path
				d="M 105 42 L 105 231 L 215 231 L 215 42"
				fill="none"
				stroke="var(--w-text-body)"
				stroke-width="3"
			/>

			<!-- Горелка снизу -->
			<rect x="104" y="235" width="112" height="14" rx="3" fill="var(--w-accent-err)" />
			<text x="160" y="245" text-anchor="middle" fill="#fff" font-size="9" font-weight="700">
				НАГРЕВ СНИЗУ ({tempIn} K)
			</text>
		</svg>

		<!-- Правая панель: баланс ударов молекул сверху и снизу -->
		<svg class="z-widget-svg" viewBox="0 0 300 275" aria-label="Баланс давления сверху и снизу поршня">
			<text x="150" y="34" text-anchor="middle" fill="var(--w-text-main)" font-size="11" font-weight="600">
				Почему поршень движется или стоит?
			</text>

			<!-- Схематический поршень по центру правой панели -->
			<rect
				x="70"
				y="126"
				width="160"
				height="18"
				rx="3"
				fill="var(--w-text-muted)"
				stroke="var(--w-text-main)"
				stroke-width="1.5"
			/>
			<text x="150" y="138" text-anchor="middle" fill="#1a1714" font-size="9.5" font-weight="700">
				ПОРШЕНЬ
			</text>

			<!-- Стрелки давления сверху (атмосфера / внешняя среда) -->
			<g stroke={tempOut > 400 ? 'var(--w-accent-err)' : 'var(--w-accent-cold)'} stroke-width="2.5">
				<line x1="100" y1={tempOut > 400 ? 64 : 88} x2="100" y2="120" />
				<line x1="150" y1={tempOut > 400 ? 64 : 88} x2="150" y2="120" />
				<line x1="200" y1={tempOut > 400 ? 64 : 88} x2="200" y2="120" />
			</g>
			<text
				x="150"
				y="54"
				text-anchor="middle"
				fill={tempOut > 400 ? '#fca5a5' : 'var(--w-accent-cold)'}
				font-size="9.5"
			>
				Удары молекул сверху ({tempOut} K)
			</text>

			<!-- Стрелки давления снизу (рабочее тело) -->
			{#if step === 1}
				<text x="150" y="174" text-anchor="middle" fill="var(--w-text-dim)" font-size="10">
					Снизу нет рабочего тела (пусто)
				</text>
			{:else}
				<g stroke="var(--w-accent)" stroke-width="2.8">
					<line x1="100" y1="204" x2="100" y2="150" />
					<line x1="150" y1="204" x2="150" y2="150" />
					<line x1="200" y1="204" x2="200" y2="150" />
				</g>
				<text x="150" y="220" text-anchor="middle" fill="var(--w-accent)" font-size="9.5">
					Удары молекул снизу ({tempIn} K)
				</text>
			{/if}

			<!-- Итоговый вердикт в рамке -->
			<rect
				x="34"
				y="234"
				width="232"
				height="26"
				rx="5"
				fill="var(--w-bg-card)"
				stroke="var(--w-border-control)"
			/>
			<text
				x="150"
				y="251"
				text-anchor="middle"
				fill={step === 2 ? 'var(--w-accent)' : 'var(--w-text-main)'}
				font-size="9.5"
				font-weight="600"
			>
				{stepInfo.forceNet}
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>{stepInfo.title}.</b> {stepInfo.desc}
		</div>
	</div>
</div>
