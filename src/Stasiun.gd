extends Reference
# 50 nama stasiun (dokumen desain Stasiun.md), dipakai berurutan tiap checkpoint.
# Dunia hanya punya 2 bangunan stasiun; namanya diganti saat kereta sudah jauh.

const NAMA := [
	"Ashford Central Station", "Westbridge Railway Station",
	"Northvale Terminal", "Blackridge Junction",
	"Eastwood Central Station", "Ravenhill Railway Station",
	"Southport Terminal", "Greyford Junction",
	"Kingsford Central Station", "Millhaven Railway Station",
	"Redmont Terminal", "Oakridge Junction",
	"Westhaven Central Station", "Ironwood Railway Station",
	"Coldwater Terminal", "Stonefield Junction",
	"Fairview Central Station", "Blackwood Railway Station",
	"Newford Terminal", "Highland Junction",
	"Crestfield Central Station", "Eastgate Railway Station",
	"Northwood Terminal", "Silverlake Junction",
	"Rockford Central Station", "Pinehurst Railway Station",
	"Brookhaven Terminal", "Whitecliff Junction",
	"Rosewood Central Station", "Oldbridge Railway Station",
	"Darkwater Terminal", "Hillcrest Junction",
	"Greenwood Central Station", "Redfield Railway Station",
	"Maplewood Terminal", "Ironbridge Junction",
	"Clearwater Central Station", "Foxhill Railway Station",
	"Northfield Terminal", "Blackwater Junction",
	"Cedarville Central Station", "Westfield Railway Station",
	"Rivergate Terminal", "Ashwood Junction",
	"Grandview Central Station", "Coldridge Railway Station",
	"Southridge Terminal", "Holloway Junction",
	"Laston Central Station", "Terminus Railway Station",
]

# hadiah koin (dokumen desain: sekitar 30, naik 1% - 10% tiap checkpoint berikutnya)
const HADIAH_AWAL := 30.0

static func nama(ke: int) -> String:
	return NAMA[posmod(ke, NAMA.size())]

static func hadiah(sebelumnya: float) -> float:
	if sebelumnya <= 0.0:
		return HADIAH_AWAL
	return sebelumnya * (1.0 + rand_range(0.01, 0.10))
