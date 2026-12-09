'use strict';
const MANIFEST = 'flutter-app-manifest';
const TEMP = 'flutter-temp-cache';
const CACHE_NAME = 'flutter-app-cache';

const RESOURCES = {"version.json": "6fe4decef2f8f9b02002a828cc3aaf5d",
"assets/shaders/ink_sparkle.frag": "ecc85a2e95f5e9f53123dcaf8cb9b6ce",
"assets/assets/images/app_icon_small.png": "9abea24a5e20e8ecab72086e6802cb47",
"assets/assets/images/header_logo_dark.png": "aaf4db8f6867d5812cf04d6aa0abc4e9",
"assets/assets/images/brand_art.png": "a0dc71705868a64839ae75ade1f43aa8",
"assets/assets/images/header_logo.png": "b6566aae36a761685cd3343cf0bd71d8",
"assets/assets/data/cities.json": "8dfade627a349a9d3b4a7fd58e1ad4fd",
"assets/assets/data/quran.json": "767f0e0b5e9ca7fcbc5e3a8ea88cf261",
"assets/assets/data/mushaf_pages.json": "df329ce5e66a25413cae93fafadc1ac7",
"assets/assets/data/extras.json": "0a428e4609512ad1dba20dfe7c66e19e",
"assets/assets/data/azkar.json": "5b8929fca23f16e5950b96fba524a3e3",
"assets/assets/data/hadith_1000.json": "eb15363a9ebf7961e61aba4e441e470d",
"assets/assets/data/tafsir_muyassar.json": "85b19a13a031354b023747a46c89157c",
"assets/assets/data/mushaf_v2.json": "68454e88a6ceb5af4dcb1504229f3fee",
"assets/assets/data/qcf2_sha256.json": "b777a7efe376ad7f27bb77932e32fe9c",
"assets/assets/fonts/Amiri-Regular.ttf": "ec11e84334894cf790512622f57e3190",
"assets/assets/fonts/Cairo-Bold.ttf": "133ffe708c5d135818a8a63eb6711a33",
"assets/assets/fonts/Cairo-SemiBold.ttf": "e746d8851384d92fb38e4c0c0c5c604b",
"assets/assets/fonts/Cairo-Regular.ttf": "7f939cff741666ac9630a69f37a53359",
"assets/assets/fonts/qcf2/QCF2543.ttf": "bde9ff89537ac9a5f66e9f7493609bc0",
"assets/assets/fonts/qcf2/QCF2347.ttf": "8bd68a3f9aca032669efa1184d891a45",
"assets/assets/fonts/qcf2/QCF2336.ttf": "51b7c1bfb78b7d43ce8dac9295af1f89",
"assets/assets/fonts/qcf2/QCF2272.ttf": "c7848dc8512d045539c6dff343260a3f",
"assets/assets/fonts/qcf2/QCF2324.ttf": "36d6ec75a5bdd9a98e107748eadaa08a",
"assets/assets/fonts/qcf2/QCF2266.ttf": "769e1043fd55db793ca8e9c44cfc895d",
"assets/assets/fonts/qcf2/QCF2112.ttf": "718dec40227f59a74da4ea64e191f99c",
"assets/assets/fonts/qcf2/QCF2595.ttf": "71b12ddda9deedd2428e6d0ce4cd2b8e",
"assets/assets/fonts/qcf2/QCF2274.ttf": "185b1f31750cc49ab3295d281354bccf",
"assets/assets/fonts/qcf2/QCF2439.ttf": "d9a76d6527e9201910dde0928d4c525a",
"assets/assets/fonts/qcf2/QCF2565.ttf": "e15981630e1168505dd4aacbcc64f9f3",
"assets/assets/fonts/qcf2/QCF2248.ttf": "1573977bcdf26fde8fba540b58a27200",
"assets/assets/fonts/qcf2/QCF2329.ttf": "76bc3ba65faa259fc2f601c426ec78f8",
"assets/assets/fonts/qcf2/QCF2176.ttf": "f5b9fadbae0819b9a378c6585a6e03ef",
"assets/assets/fonts/qcf2/QCF2598.ttf": "2c511a3c17e77b9c328dc39660e628a5",
"assets/assets/fonts/qcf2/QCF2566.ttf": "01aa5ff45db70b3854cf7885e0c15db4",
"assets/assets/fonts/qcf2/QCF2130.ttf": "1712e32d824093671a2dba624e04efef",
"assets/assets/fonts/qcf2/QCF2382.ttf": "95e4236b402169270b7fc7171b8b18b7",
"assets/assets/fonts/qcf2/QCF2342.ttf": "2efe229623060d98a9cb2da77edc3c97",
"assets/assets/fonts/qcf2/QCF2496.ttf": "6c409424215e63c789cbca05e7dbf940",
"assets/assets/fonts/qcf2/QCF2602.ttf": "cbef5fdba5d6041ebbcde616d7cc80fb",
"assets/assets/fonts/qcf2/QCF2395.ttf": "893dcb494e4ae92312e5476864abfc2d",
"assets/assets/fonts/qcf2/QCF2077.ttf": "943787d44badf0462e4a901c3b02f1df",
"assets/assets/fonts/qcf2/QCF2315.ttf": "5575d2aac37243c9816256abd4525f3c",
"assets/assets/fonts/qcf2/QCF2603.ttf": "f57f860c58040cc1a8e751cdaaf63e4c",
"assets/assets/fonts/qcf2/QCF2398.ttf": "90e3be77dd58a164b6a215556e0edebf",
"assets/assets/fonts/qcf2/QCF2555.ttf": "cd3560290d4a16299bb4818e71ce6d99",
"assets/assets/fonts/qcf2/QCF2297.ttf": "9d81c46fa4d33503d4c801a6c55ce4a0",
"assets/assets/fonts/qcf2/QCF2095.ttf": "3d076bcb7767944bd03dd964e4397d74",
"assets/assets/fonts/qcf2/QCF2533.ttf": "201fe0d38c757075a5ecf73702a20a7a",
"assets/assets/fonts/qcf2/QCF2546.ttf": "fba3b610224e3149a29fb4d43cfbebf0",
"assets/assets/fonts/qcf2/QCF2404.ttf": "9bdd37f377ad1b1892d89b27d92a60ba",
"assets/assets/fonts/qcf2/QCF2312.ttf": "e7b7c65f75d7bc0a7cf8a32dfd51d4ba",
"assets/assets/fonts/qcf2/QCF2492.ttf": "47aadbd5121564662930b4885967d1b6",
"assets/assets/fonts/qcf2/QCF2287.ttf": "b30a9510c33edd356b9bc2fe453db136",
"assets/assets/fonts/qcf2/QCF2206.ttf": "2d8791a5dd9416bbbc11d6bcd77fb1b9",
"assets/assets/fonts/qcf2/QCF2351.ttf": "9377945e92204ba02f5597ce1aabcb1c",
"assets/assets/fonts/qcf2/QCF2244.ttf": "471beb6b035417f8e664d195873b4a73",
"assets/assets/fonts/qcf2/QCF2220.ttf": "912211071859eeb56de6789cf9f59582",
"assets/assets/fonts/qcf2/QCF2410.ttf": "324f3b9493074495ca500eb7f37d528a",
"assets/assets/fonts/qcf2/QCF2267.ttf": "9fc0711b3396ab8d2340cf13221f9486",
"assets/assets/fonts/qcf2/QCF2594.ttf": "48cf2116ce546ba6f7d7f00d53de01bd",
"assets/assets/fonts/qcf2/QCF2071.ttf": "3c896cc003ae2721ed3a5e088a3c64af",
"assets/assets/fonts/qcf2/QCF2451.ttf": "26b608c6bd8f3b339d2466c0964d30e4",
"assets/assets/fonts/qcf2/QCF2162.ttf": "f6cf6681097e40f5f6c19cf5d7d7e27d",
"assets/assets/fonts/qcf2/QCF2365.ttf": "1b128069f3c25e1b81c8a79da104d867",
"assets/assets/fonts/qcf2/QCF2460.ttf": "8fb3de56d75d039efbf4df3bfc0b21a9",
"assets/assets/fonts/qcf2/QCF2331.ttf": "25438f14f0b4e693dafefcbfb503e349",
"assets/assets/fonts/qcf2/QCF2354.ttf": "5bebe776e6768c81deae95d1369d27d0",
"assets/assets/fonts/qcf2/QCF2396.ttf": "e89a8ee4d45fa2895dbddc07ea16edc4",
"assets/assets/fonts/qcf2/QCF2011.ttf": "24e634f25aab4ba6d0cfc3ee2fc6e557",
"assets/assets/fonts/qcf2/QCF2318.ttf": "f802d68c29c2c9ff9ba9cf29240fcfbb",
"assets/assets/fonts/qcf2/QCF2316.ttf": "209414298c08851e8ce4cdc07f35f691",
"assets/assets/fonts/qcf2/QCF2562.ttf": "b2fbf5001f71960a6079ecec49f1e928",
"assets/assets/fonts/qcf2/QCF2541.ttf": "aa9a761b5f68e6921f8c48d73a290520",
"assets/assets/fonts/qcf2/QCF2426.ttf": "7381da4e66b5cd764e80ab4558d6c14c",
"assets/assets/fonts/qcf2/QCF2313.ttf": "940794d5ff17da9389be827d4437e6b5",
"assets/assets/fonts/qcf2/QCF2574.ttf": "ce58e543b52e71f860d6c1b0facb1b0e",
"assets/assets/fonts/qcf2/QCF2110.ttf": "7cc6beb12f104021716c6432d3e00e9a",
"assets/assets/fonts/qcf2/QCF2227.ttf": "f9b74b45cccacedd1521485f17ebd60a",
"assets/assets/fonts/qcf2/QCF2108.ttf": "910f54efe99e121378607f701ddd0c46",
"assets/assets/fonts/qcf2/QCF2189.ttf": "98f33e900e585d9352905cdf3dc9862a",
"assets/assets/fonts/qcf2/QCF2155.ttf": "2b67768255a1ce34c5086f98534ce7d8",
"assets/assets/fonts/qcf2/QCF2505.ttf": "12d1412615db1e26a19d8fbbbb5087f7",
"assets/assets/fonts/qcf2/QCF2009.ttf": "29a16fa503ccafe46726cb2d3e79c475",
"assets/assets/fonts/qcf2/QCF2065.ttf": "7bed07f0d814bcba8af0bfe090e10cf2",
"assets/assets/fonts/qcf2/QCF2255.ttf": "cf0a8c419e5c3d0b14f777b85c16fe63",
"assets/assets/fonts/qcf2/QCF2051.ttf": "b5c02000a31e69ff1dbdd50540e001c7",
"assets/assets/fonts/qcf2/QCF2467.ttf": "9f5c2f75c4c540c10b4c7cdb828fb708",
"assets/assets/fonts/qcf2/QCF2133.ttf": "393a91464f1200fb0e39e0fc4cc1284c",
"assets/assets/fonts/qcf2/QCF2290.ttf": "9b415ba7d65c336d2326ff6e0e4cba9a",
"assets/assets/fonts/qcf2/QCF2352.ttf": "1d0831662e205e2cbf5e3ddbc3b20526",
"assets/assets/fonts/qcf2/QCF2525.ttf": "0f805835efe97f28f66087b53070686a",
"assets/assets/fonts/qcf2/QCF2521.ttf": "e388ffcf86acfd8bf14659c55565fe5f",
"assets/assets/fonts/qcf2/QCF2069.ttf": "d649169ef6edd5723743089cef5ae7fe",
"assets/assets/fonts/qcf2/QCF2415.ttf": "c51adf367c0393c7bcb951fa3f969612",
"assets/assets/fonts/qcf2/QCF2003.ttf": "d74d7fcc9ed072b1a7cb205183ef20e2",
"assets/assets/fonts/qcf2/QCF2030.ttf": "312ce6c8663403777c9616b42dce3965",
"assets/assets/fonts/qcf2/QCF2107.ttf": "e3b68b02c1f2a044088c538513845a28",
"assets/assets/fonts/qcf2/QCF2374.ttf": "4e540ef44469bea9ebef396e1016188c",
"assets/assets/fonts/qcf2/QCF2020.ttf": "295b7465f98a5abd06cb0ef18d8fe988",
"assets/assets/fonts/qcf2/QCF2291.ttf": "de47e2ae0c7970987c06ff27ff7730cc",
"assets/assets/fonts/qcf2/QCF2548.ttf": "fe2991fbc227f3ba357e07db4995fc9a",
"assets/assets/fonts/qcf2/QCF2105.ttf": "65c5ee3c3ea6a4cd09c88e70d61788aa",
"assets/assets/fonts/qcf2/QCF2061.ttf": "93ab26c7842e50592897c1c7a37d99f6",
"assets/assets/fonts/qcf2/QCF2006.ttf": "3328ff50238e176ee63e1880432e148c",
"assets/assets/fonts/qcf2/QCF2420.ttf": "7fe3259d02bcc26580b564ce1b8a9311",
"assets/assets/fonts/qcf2/QCF2234.ttf": "07c82c86e14ebc90a46699c804c6003b",
"assets/assets/fonts/qcf2/QCF2484.ttf": "cb20e7478cf41e27332e5f70d57a66be",
"assets/assets/fonts/qcf2/QCF2325.ttf": "08ba15826b26336f67ffca386dccce35",
"assets/assets/fonts/qcf2/QCF2567.ttf": "673bb8714676a5b73a04e16b5968bcd2",
"assets/assets/fonts/qcf2/QCF2104.ttf": "72ddda32d616cb7ec77217c23dee95b4",
"assets/assets/fonts/qcf2/QCF2488.ttf": "b044a726c6f1d311ba62e47e34ad6d8d",
"assets/assets/fonts/qcf2/QCF2583.ttf": "4c4c32b6bd51c9e3defb94900ed50d23",
"assets/assets/fonts/qcf2/QCF2479.ttf": "040727a152e378a8bfded1dedb4cdaf4",
"assets/assets/fonts/qcf2/QCF2150.ttf": "086aad4265c8154c3bc7ffea1b73d2d8",
"assets/assets/fonts/qcf2/QCF2190.ttf": "f929a5a4120ab95224fd6a12c0bf1e36",
"assets/assets/fonts/qcf2/QCF2294.ttf": "ba438c77a2162869563c082e03e81e02",
"assets/assets/fonts/qcf2/QCF2057.ttf": "7c4b79d8ed1b853c63a383a167efe53f",
"assets/assets/fonts/qcf2/QCF2534.ttf": "67ffdbf66dbe9763cb9d7108afbd91dd",
"assets/assets/fonts/qcf2/QCF2578.ttf": "cc1f775711621478df117204aa341627",
"assets/assets/fonts/qcf2/QCF2125.ttf": "75454afb4f6896809c7dcb18baca064c",
"assets/assets/fonts/qcf2/QCF2350.ttf": "f6b31e9793ec773576aadfecdd36f0da",
"assets/assets/fonts/qcf2/QCF2175.ttf": "b994d85e67739ace67fed9935d6bafed",
"assets/assets/fonts/qcf2/QCF2560.ttf": "6e7479f8bcd63e674e1fa64ccc1e96fb",
"assets/assets/fonts/qcf2/QCF2262.ttf": "eddd4a997ad460aed8b364793f2336a1",
"assets/assets/fonts/qcf2/QCF2321.ttf": "7ab71b45277c62ebc949d43ebc5fb70f",
"assets/assets/fonts/qcf2/QCF2118.ttf": "8315088bbff0f5e401e20bd761585ec9",
"assets/assets/fonts/qcf2/QCF2238.ttf": "18c6e8aa09b8b45c16334e0001db0e93",
"assets/assets/fonts/qcf2/README.txt": "de268d359b14c3819e1d9dff67ce829a",
"assets/assets/fonts/qcf2/QCF2384.ttf": "f21300dd803636a4ce459b7c04f2b44a",
"assets/assets/fonts/qcf2/QCF2007.ttf": "22a6895f84ae7762f97520b10f96cca7",
"assets/assets/fonts/qcf2/QCF2448.ttf": "56d8207e89afa47a5e42cfbd2c6a9b9f",
"assets/assets/fonts/qcf2/QCF2159.ttf": "0865d472466a782a53c5a6ecdb4f5bcb",
"assets/assets/fonts/qcf2/QCF2373.ttf": "1b287947a9942d9a3f8956ec48b75c7f",
"assets/assets/fonts/qcf2/QCF2391.ttf": "b71aa1e92ecabf0fe47d0226818973fd",
"assets/assets/fonts/qcf2/QCF2225.ttf": "800e2d87ab03ea5b84c0f490d0949e5c",
"assets/assets/fonts/qcf2/QCF2561.ttf": "511f064a495fd932e89bc1adde7a5a68",
"assets/assets/fonts/qcf2/QCF2275.ttf": "134881588862f42de5edd051814b73af",
"assets/assets/fonts/qcf2/QCF2366.ttf": "265ea90ae14b6fc681888645973a3215",
"assets/assets/fonts/qcf2/QCF2202.ttf": "aba59e42890e778602b53536fae35beb",
"assets/assets/fonts/qcf2/QCF2247.ttf": "7b220c0dbc629053ab151581f468d8ca",
"assets/assets/fonts/qcf2/QCF2498.ttf": "cecab9d855c0a5eecc1423321a578039",
"assets/assets/fonts/qcf2/QCF2100.ttf": "565ded271632301097103981bd621078",
"assets/assets/fonts/qcf2/QCF2271.ttf": "8e526bf87d4498a5b6221a15050c1b23",
"assets/assets/fonts/qcf2/QCF2511.ttf": "1416aaf6766b3886fc6b005a04078c73",
"assets/assets/fonts/qcf2/QCF2200.ttf": "540fb492ac69978be6a1ff5edd12b950",
"assets/assets/fonts/qcf2/QCF2597.ttf": "3617dfdc6ba30c629e1089f1dac18509",
"assets/assets/fonts/qcf2/QCF2346.ttf": "e9a01ce2ea74e0b7e537382b26c453f4",
"assets/assets/fonts/qcf2/QCF2012.ttf": "80ca9b8d1cfa023383b47df8b2d5f83d",
"assets/assets/fonts/qcf2/QCF2142.ttf": "f8b46b79fa5e5de53589309122092d53",
"assets/assets/fonts/qcf2/QCF2295.ttf": "af16fe6dff9673e50cdb267c399b676e",
"assets/assets/fonts/qcf2/QCF2041.ttf": "8d91d44d549afca272c88ce2cfc6ff8f",
"assets/assets/fonts/qcf2/QCF2050.ttf": "8acf367d6c19a02f7feb1585e1e0b7c7",
"assets/assets/fonts/qcf2/QCF2055.ttf": "14cf38600b0d3d370f5e4cd689ca7fe0",
"assets/assets/fonts/qcf2/QCF2300.ttf": "357b8ffa5e9a3c40662c597fac457a08",
"assets/assets/fonts/qcf2/QCF2052.ttf": "84f71af33f47f1bbdb09c90c7f18edd7",
"assets/assets/fonts/qcf2/QCF2139.ttf": "25e12647d1cf153ce5ea21c16eff7e4a",
"assets/assets/fonts/qcf2/QCF2558.ttf": "43cd898830d0f0b4501c1c960e35e4b8",
"assets/assets/fonts/qcf2/QCF2510.ttf": "6edb8621cfebd3a52df492e1bf18ceec",
"assets/assets/fonts/qcf2/QCF2601.ttf": "a37f81160c32dac07b20c20bb1b93cfd",
"assets/assets/fonts/qcf2/QCF2043.ttf": "3f2a8ba88de863e115ebb996fc965609",
"assets/assets/fonts/qcf2/QCF2299.ttf": "0cad9f61f134c6cbde9347f418d1045c",
"assets/assets/fonts/qcf2/QCF2337.ttf": "47cb6916afb9c5d32edc80b122aaaae5",
"assets/assets/fonts/qcf2/QCF2515.ttf": "cc1b7a270d9e9759e2aa39ddca89d774",
"assets/assets/fonts/qcf2/QCF2277.ttf": "5b7b4334856e8873ba887065e051a649",
"assets/assets/fonts/qcf2/QCF2423.ttf": "f24d84febb396e157212fb7031cee8b3",
"assets/assets/fonts/qcf2/QCF2298.ttf": "b30cec67665b0f820fb17ad1c44cd444",
"assets/assets/fonts/qcf2/QCF2128.ttf": "068fdccb6718fd4205ee58cb37e1b90c",
"assets/assets/fonts/qcf2/QCF2592.ttf": "9d18f6658fccd331a137e4b28a158926",
"assets/assets/fonts/qcf2/QCF2553.ttf": "a573abafde9132a0cae04d72092dc18d",
"assets/assets/fonts/qcf2/QCF2542.ttf": "e8af4919a7a3dc075a100593be4900fe",
"assets/assets/fonts/qcf2/QCF2082.ttf": "42cf19d0d48b645276477f0373b08654",
"assets/assets/fonts/qcf2/QCF2334.ttf": "5172d465651e65bab39fec82450e4c03",
"assets/assets/fonts/qcf2/QCF2210.ttf": "8846587a6b3abb64998fcb78955180b6",
"assets/assets/fonts/qcf2/QCF2037.ttf": "fcf4a91cc3e244bf8311c6a307fd80e2",
"assets/assets/fonts/qcf2/QCF2433.ttf": "5b4d9d29f6bb1a37f2a41f19ef12f2be",
"assets/assets/fonts/qcf2/QCF2198.ttf": "64a4ea3b300c943f87564501a0e5228a",
"assets/assets/fonts/qcf2/QCF2519.ttf": "fec70242c4c5a53eff7d93ec405b5128",
"assets/assets/fonts/qcf2/QCF2074.ttf": "832adea00250231f11d682489850aa6d",
"assets/assets/fonts/qcf2/QCF2563.ttf": "542b662256d2be5b43f6fe28fa70fcad",
"assets/assets/fonts/qcf2/QCF2094.ttf": "4f67ac7b84e7ab70416b0000aee61a34",
"assets/assets/fonts/qcf2/QCF2509.ttf": "3cbbc0cecc953632ebdf925427e5a901",
"assets/assets/fonts/qcf2/QCF2203.ttf": "47e53391667c4f8b3e51e58d9e00376a",
"assets/assets/fonts/qcf2/QCF2355.ttf": "e76ecb25b21252bd62a73314a9cb10ad",
"assets/assets/fonts/qcf2/QCF2462.ttf": "1b8182eb77dce0be67f1096e34c46ea8",
"assets/assets/fonts/qcf2/QCF2459.ttf": "2eeae943d0ccae3a05644e10716ca6e2",
"assets/assets/fonts/qcf2/QCF2199.ttf": "4d2057050ed95bfd3752a9cc124c3145",
"assets/assets/fonts/qcf2/QCF2117.ttf": "4f4b0b1d96e70bad51cd0db766e7fd9f",
"assets/assets/fonts/qcf2/QCF2229.ttf": "c48ddc785da5fb1dbef09cea4bc5e727",
"assets/assets/fonts/qcf2/QCF2537.ttf": "844e6b9e577f7cbb3567d3a7b959c950",
"assets/assets/fonts/qcf2/QCF2444.ttf": "205fe97c353280f4439ae2542fe2ec21",
"assets/assets/fonts/qcf2/QCF2376.ttf": "da45ef7c42cc9cf2c64eb109736940d4",
"assets/assets/fonts/qcf2/QCF2269.ttf": "2c1b5060750c7d1c2eab955fbaee95e8",
"assets/assets/fonts/qcf2/QCF2528.ttf": "15b12028b10ad606e5457ee1cd25e4e7",
"assets/assets/fonts/qcf2/QCF2539.ttf": "ed64c1948a3f752f523aabee35d47ca8",
"assets/assets/fonts/qcf2/QCF2097.ttf": "31d72f2b7fd007440a5023dcd3b8bea8",
"assets/assets/fonts/qcf2/QCF2099.ttf": "bf68375a84ebf2187f0bbcad8b79402b",
"assets/assets/fonts/qcf2/QCF2364.ttf": "ebb4f6671fc4ef0ff1b25ce11bdc9ed9",
"assets/assets/fonts/qcf2/QCF2472.ttf": "62ed10423ce78b21f8e103790c7bfad7",
"assets/assets/fonts/qcf2/QCF2414.ttf": "91c4bfcaaac1d75ea0b74e12f52a58db",
"assets/assets/fonts/qcf2/QCF2582.ttf": "1cdfaf27fa80d602bcd6c1d3685f797f",
"assets/assets/fonts/qcf2/QCF2079.ttf": "75dbfe166c48770ee51512d46a13542f",
"assets/assets/fonts/qcf2/QCF2204.ttf": "1fe32dbd5f27070f8b76bf6a040a07f1",
"assets/assets/fonts/qcf2/QCF2449.ttf": "d4e95375a63205dd2d964fb696cd7fd7",
"assets/assets/fonts/qcf2/QCF2579.ttf": "75e60286c0b39677e22f547f7281454c",
"assets/assets/fonts/qcf2/QCF2182.ttf": "05e5c7392348a275553b1b6cb573b9ea",
"assets/assets/fonts/qcf2/QCF2430.ttf": "d81fe65227175a6a5e5332d8f857bd91",
"assets/assets/fonts/qcf2/QCF2170.ttf": "78e0db46c136ea161afc209856b110e8",
"assets/assets/fonts/qcf2/QCF2527.ttf": "ab35ec87a8c385c971cefb460eefb94d",
"assets/assets/fonts/qcf2/QCF2053.ttf": "e201f748c55a98a2a65dbc17faefae88",
"assets/assets/fonts/qcf2/QCF2263.ttf": "18b19c78c4a71add629b446e5985ded5",
"assets/assets/fonts/qcf2/QCF2335.ttf": "a0eed02c38c904c1c083dceebf823c8c",
"assets/assets/fonts/qcf2/QCF2580.ttf": "26671c9b1bbfbfb8dc8fb93b98dcef35",
"assets/assets/fonts/qcf2/QCF2168.ttf": "4d61257f8d33eb2c86e0e26327999dee",
"assets/assets/fonts/qcf2/QCF2076.ttf": "e561808ac534850cd83c9cdf282ef62a",
"assets/assets/fonts/qcf2/QCF2208.ttf": "eade0023f277edc7fecce81c4d2f36eb",
"assets/assets/fonts/qcf2/QCF2068.ttf": "5eb8badc16a7d145d2c1ecee003d1ceb",
"assets/assets/fonts/qcf2/QCF2289.ttf": "e8b1461ab200d8244575f95de3431e46",
"assets/assets/fonts/qcf2/QCF2328.ttf": "d79741bebddae12e39c7de37cfd279d0",
"assets/assets/fonts/qcf2/QCF2233.ttf": "a530ac07d60b4f8d01339a15e407d2ad",
"assets/assets/fonts/qcf2/QCF2308.ttf": "08238e6ee958ae909c085a1a6d0f1b81",
"assets/assets/fonts/qcf2/QCF2252.ttf": "6847a764c9cd21d38b78e7e4ef7cb9cc",
"assets/assets/fonts/qcf2/QCF2500.ttf": "70e8bea2d2c13abcefd76d26694dfcd2",
"assets/assets/fonts/qcf2/QCF2424.ttf": "188d7d329d79888cf567c9c7583da9e9",
"assets/assets/fonts/qcf2/QCF2584.ttf": "cd3d8064b024972f178214c06d35832b",
"assets/assets/fonts/qcf2/QCF2480.ttf": "f3d52ad949e456948bc54fdaf0c3a6dc",
"assets/assets/fonts/qcf2/QCF2276.ttf": "58655ab28d5c4c3ddc10ea3204c24a33",
"assets/assets/fonts/qcf2/QCF2512.ttf": "44fbc2fc64f9025f043c81210cc4e206",
"assets/assets/fonts/qcf2/QCF2080.ttf": "a9154a9d5c3b223d3ba1087637616174",
"assets/assets/fonts/qcf2/QCF2453.ttf": "a4201bb335b9a6fb08d8e5d82c7917ce",
"assets/assets/fonts/qcf2/QCF2502.ttf": "237348de30d81783be2d085f85cce6f0",
"assets/assets/fonts/qcf2/QCF2184.ttf": "a09e8d916ddb333edb0a809d3f657edc",
"assets/assets/fonts/qcf2/QCF2322.ttf": "72a4ae9d844efb18cd54dbfbb12d4ea5",
"assets/assets/fonts/qcf2/QCF2132.ttf": "1e6ca6adbf70b85aa0ea1eb99728a9f8",
"assets/assets/fonts/qcf2/QCF2303.ttf": "ee7ccadf163e2698996f53d54f0b7367",
"assets/assets/fonts/qcf2/QCF2180.ttf": "bf6bb12d66c8c32c7fc0c813f86d778e",
"assets/assets/fonts/qcf2/QCF2491.ttf": "8617d6fc26a1142a048ad999aa935b09",
"assets/assets/fonts/qcf2/QCF2239.ttf": "9fcaab4b6d21d3c269457b4ac248b0bf",
"assets/assets/fonts/qcf2/QCF2166.ttf": "83f218dfb8a00ca4319cc06bd6e5e56a",
"assets/assets/fonts/qcf2/QCF2219.ttf": "39fc6f00e15433902b7ccab7765d2ab9",
"assets/assets/fonts/qcf2/QCF2317.ttf": "dfe34e0c7b4e861c9dd65182d793c9f0",
"assets/assets/fonts/qcf2/QCF2172.ttf": "f0cbe13d4a000d2d5911acaf04208520",
"assets/assets/fonts/qcf2/QCF2268.ttf": "1d0c2cdbb017329fd45a9df429016246",
"assets/assets/fonts/qcf2/QCF2507.ttf": "3d8efaab02f5c4762dc830c738d5e7cf",
"assets/assets/fonts/qcf2/QCF2518.ttf": "11f3f04c6b6774a773e9d25e50f2afd4",
"assets/assets/fonts/qcf2/QCF2464.ttf": "bba424abfd217a842edf6c26c243e963",
"assets/assets/fonts/qcf2/QCF2192.ttf": "74bed11a66673cb018392085481d7eae",
"assets/assets/fonts/qcf2/QCF2027.ttf": "380e189b84f29fa34fa80d7de0014b61",
"assets/assets/fonts/qcf2/QCF2047.ttf": "a3fab43e8773b6e9edb21f7ada2b8305",
"assets/assets/fonts/qcf2/QCF2339.ttf": "25f3e47fb54038c23ea960a9d7100f20",
"assets/assets/fonts/qcf2/QCF2078.ttf": "16c154046d30fda1c815c65fa6b81b5f",
"assets/assets/fonts/qcf2/QCF2540.ttf": "832a14c935a21daf4108411e8a291575",
"assets/assets/fonts/qcf2/QCF2249.ttf": "79cc8577e116ab56b5e782ec9aa1133d",
"assets/assets/fonts/qcf2/QCF2405.ttf": "85cccb0e3e67d8f28f6148b2bacb496a",
"assets/assets/fonts/qcf2/QCF2214.ttf": "92a1207341cf406a6b0f2ee840f2bc66",
"assets/assets/fonts/qcf2/QCF2040.ttf": "b009633d0a1c31270dc0cf2007752ec3",
"assets/assets/fonts/qcf2/QCF2513.ttf": "ba73e3f199f8f5a0e0f0bea8c43cdc09",
"assets/assets/fonts/qcf2/QCF2493.ttf": "7b22c3dd236a10f7f8476fcc807f8fa8",
"assets/assets/fonts/qcf2/QCF2035.ttf": "7787e52985b4b308174bb1e296577d05",
"assets/assets/fonts/qcf2/QCF2419.ttf": "5a646bee037afecd0b5f90dc4d198a62",
"assets/assets/fonts/qcf2/QCF2586.ttf": "513ae2b64265ad6178a708cfd4f48b85",
"assets/assets/fonts/qcf2/QCF2481.ttf": "9ca9e0715766ba74c528bfdad3a64b8a",
"assets/assets/fonts/qcf2/QCF2241.ttf": "2d5e8ef922c3ce6a29f43e0a2f737466",
"assets/assets/fonts/qcf2/QCF2408.ttf": "376b4f70e47a9763c5d0826a47d873a9",
"assets/assets/fonts/qcf2/QCF2309.ttf": "f97ed671c33aa936af51820767437cc0",
"assets/assets/fonts/qcf2/QCF2447.ttf": "a2fefa56b9d6c63d8f2b84e68b605372",
"assets/assets/fonts/qcf2/QCF2577.ttf": "f8258dc61c35d87458fc3d34826811af",
"assets/assets/fonts/qcf2/QCF2177.ttf": "f56a3343f5d1bd9c5f228f820a72e500",
"assets/assets/fonts/qcf2/QCF2046.ttf": "d3dd0a4dcc77f899fa382bb0289eb534",
"assets/assets/fonts/qcf2/QCF2341.ttf": "ce53f74ed45113ca48f02b0e7bfed04c",
"assets/assets/fonts/qcf2/QCF2224.ttf": "b340d377ca759fe723214e9d84f20ea5",
"assets/assets/fonts/qcf2/QCF2301.ttf": "c6b0489868d4d448e5e74719bb20a4b1",
"assets/assets/fonts/qcf2/QCF2185.ttf": "87201403876863f5d171a7094a32dd4e",
"assets/assets/fonts/qcf2/QCF2576.ttf": "76017bdce1ed0334e7e3e34b79a65bfb",
"assets/assets/fonts/qcf2/QCF2330.ttf": "76b3f881c5a59b956270de42e22bce71",
"assets/assets/fonts/qcf2/QCF2358.ttf": "2ea593d707ef776928abc5013a68160f",
"assets/assets/fonts/qcf2/QCF2111.ttf": "69d9d99aab63359722dfde00261cf2f7",
"assets/assets/fonts/qcf2/QCF2456.ttf": "08fa528a34e5063a061c403fca5c610d",
"assets/assets/fonts/qcf2/QCF2283.ttf": "054882904189c4d87965138d604ec294",
"assets/assets/fonts/qcf2/QCF2149.ttf": "29e2c3478bfeecf2849ccb3d0addf1f3",
"assets/assets/fonts/qcf2/QCF2056.ttf": "7171051c71475661bd75ebd163cbb96f",
"assets/assets/fonts/qcf2/QCF2033.ttf": "ba5f5f2ec7e44dc896a161928ce3cce3",
"assets/assets/fonts/qcf2/QCF2156.ttf": "f408aa627c61a7cc2e457521f670086f",
"assets/assets/fonts/qcf2/QCF2042.ttf": "0bb1e4a978b7670a6f34102cf93c1301",
"assets/assets/fonts/qcf2/QCF2517.ttf": "e9d432583aa2715b926d00018ebcf091",
"assets/assets/fonts/qcf2/QCF2434.ttf": "e770ec8717baef06f2b1ab16acd8a2ad",
"assets/assets/fonts/qcf2/QCF2372.ttf": "9ae3b0cf53fde1b0d0ade3d1a9f7e997",
"assets/assets/fonts/qcf2/QCF2222.ttf": "07fa02456ba92faf3bbd96313c59668e",
"assets/assets/fonts/qcf2/QCF2369.ttf": "fae88b9fba55ab41a596944364859726",
"assets/assets/fonts/qcf2/QCF2031.ttf": "715ec0cd242ba0501ce2f99c2ee1c09e",
"assets/assets/fonts/qcf2/QCF2604.ttf": "7d85b6001442f7d1e972149d40b37264",
"assets/assets/fonts/qcf2/QCF2590.ttf": "4f41a3301e93333de940f38f68ccc5fe",
"assets/assets/fonts/qcf2/QCF2302.ttf": "1f86708cee1fcd49d4a43e0035b6f635",
"assets/assets/fonts/qcf2/QCF2591.ttf": "46105e8d4af23d73ddd762fbf56e359e",
"assets/assets/fonts/qcf2/QCF2370.ttf": "a235a4e5b5af34a2593ace93815dc11c",
"assets/assets/fonts/qcf2/QCF2343.ttf": "760bece9543241ebb9938079fe8e4c80",
"assets/assets/fonts/qcf2/QCF2327.ttf": "ca76f5dc16343ac485e3e95c35951b69",
"assets/assets/fonts/qcf2/QCF2129.ttf": "3d1d8058af077c383e1ffb703ffe1e83",
"assets/assets/fonts/qcf2/QCF2286.ttf": "cbf727a3ccbbda20288639a9f49afd92",
"assets/assets/fonts/qcf2/QCF2362.ttf": "010a0f5f843446f1ea2cf77111ed573f",
"assets/assets/fonts/qcf2/QCF2270.ttf": "20d61d5eec03de21102f069d2d6e31fa",
"assets/assets/fonts/qcf2/QCF2418.ttf": "ec09f6a4458040eb1019f21d8ef6738e",
"assets/assets/fonts/qcf2/QCF2211.ttf": "d3487ff764603f264c098e9dd27bcbd2",
"assets/assets/fonts/qcf2/QCF2223.ttf": "6404cbf80989528fcb34eb2c7203f6ad",
"assets/assets/fonts/qcf2/QCF2386.ttf": "125c2389d02a18f9d556d15381f8552e",
"assets/assets/fonts/qcf2/QCF2045.ttf": "6dcd28b927dcd97c5e839250c2b0c4c3",
"assets/assets/fonts/qcf2/QCF2524.ttf": "8b00de2b2f4c62ad4faed3c2f59d7019",
"assets/assets/fonts/qcf2/QCF2015.ttf": "8b3a941ab9b6333e028626f24e5f6042",
"assets/assets/fonts/qcf2/QCF2501.ttf": "b24bc131021d7f53bd03dbce265fb048",
"assets/assets/fonts/qcf2/QCF2254.ttf": "5e48578540335745c4653d13f9b3234c",
"assets/assets/fonts/qcf2/QCF2067.ttf": "d45be2ab0d0b028f21ab249354ae3974",
"assets/assets/fonts/qcf2/QCF2018.ttf": "be9ba95608ccf40e7700cd49f30a3223",
"assets/assets/fonts/qcf2/QCF2196.ttf": "f25aa7bfef195f6757a8bb9cb64f4606",
"assets/assets/fonts/qcf2/QCF2402.ttf": "0393708c5aaed1346fc50f2d1a97df3a",
"assets/assets/fonts/qcf2/QCF2593.ttf": "b90b6212e345542c510d1dd2b62f2012",
"assets/assets/fonts/qcf2/QCF2557.ttf": "8e351ee18565abaf449cd4769a8edb53",
"assets/assets/fonts/qcf2/QCF2091.ttf": "992c402fc0be6a709a0e480da288ad02",
"assets/assets/fonts/qcf2/QCF2209.ttf": "a22ec8dccb9dfd9bfef4931ad05f5881",
"assets/assets/fonts/qcf2/QCF2039.ttf": "79ed93a21906c94550817c76eb169af3",
"assets/assets/fonts/qcf2/QCF2173.ttf": "e2a41a283d8fba01ab21d9c0d1cc8072",
"assets/assets/fonts/qcf2/QCF2197.ttf": "82fb287eec6ab442fcd3e1762f0ac089",
"assets/assets/fonts/qcf2/QCF2403.ttf": "c84818415148239748f614554f619e30",
"assets/assets/fonts/qcf2/QCF2008.ttf": "dcb27967b8f61870d89993fae6622b3b",
"assets/assets/fonts/qcf2/QCF2530.ttf": "9b09ae2d1d126e8d20faa453a5f18a2d",
"assets/assets/fonts/qcf2/QCF2216.ttf": "ff96e55616f02590e1d1c1cc72e5e0f2",
"assets/assets/fonts/qcf2/QCF2106.ttf": "dcb0b08c6dc88f1f55f753acb4441a25",
"assets/assets/fonts/qcf2/QCF2187.ttf": "d43c6102071c34ec38722e3f1e7700a8",
"assets/assets/fonts/qcf2/QCF2114.ttf": "523c0e0f5459722a61b719a4f2479914",
"assets/assets/fonts/qcf2/QCF2123.ttf": "4d769847094a69071f0aea836bcf2b72",
"assets/assets/fonts/qcf2/QCF2236.ttf": "6af0e090283e80c5c99cc8f5200de34c",
"assets/assets/fonts/qcf2/QCF2585.ttf": "e260869843506c3afe1d4e662272b219",
"assets/assets/fonts/qcf2/QCF2441.ttf": "dd0aca9611f8694c8946e422bcab983f",
"assets/assets/fonts/qcf2/QCF2482.ttf": "98d23551d88386b9fb0a5c54ed667990",
"assets/assets/fonts/qcf2/QCF2466.ttf": "5a72886fe6db66ef7620d8072219e926",
"assets/assets/fonts/qcf2/QCF2093.ttf": "1745047cd5d8c67d537f80e3ff0b691f",
"assets/assets/fonts/qcf2/QCF2141.ttf": "c2ad080e989f7cfba8be1100f37ad707",
"assets/assets/fonts/qcf2/QCF2109.ttf": "733ccf84818713dbf33d10ebf8c7db22",
"assets/assets/fonts/qcf2/QCF2201.ttf": "07c7594aaf8e846f6b0f6e865e06e174",
"assets/assets/fonts/qcf2/QCF2288.ttf": "ee5006be34bea917981a56cd7782b05c",
"assets/assets/fonts/qcf2/QCF2264.ttf": "b1940e9a6f539af0740af6d7d2d47ccf",
"assets/assets/fonts/qcf2/QCF2494.ttf": "94b0519bb52745122ccce97b5a05df01",
"assets/assets/fonts/qcf2/QCF2164.ttf": "59427602be99bb30ae2f49b71d6c5ea1",
"assets/assets/fonts/qcf2/QCF2394.ttf": "cae6caf968efe4e5595368a7db91fbb0",
"assets/assets/fonts/qcf2/QCF2103.ttf": "fb11ec77db448134845c29c2629cb58a",
"assets/assets/fonts/qcf2/QCF2151.ttf": "3eaf1da758f035f5412f53e1d74e5fc2",
"assets/assets/fonts/qcf2/QCF2171.ttf": "684a407e527bbd6c1d5dd14f36cfc568",
"assets/assets/fonts/qcf2/QCF2407.ttf": "b86a40ad9802ae2c2d8454479e94369e",
"assets/assets/fonts/qcf2/QCF2004.ttf": "f23a3c8f35b223cc4a9a12b8b8aae16f",
"assets/assets/fonts/qcf2/QCF2438.ttf": "cb3e3b9fb9444e12b83281ba701dcf67",
"assets/assets/fonts/qcf2/QCF2165.ttf": "df6edc4a2ffcabc5fc67d0d4e38f85c4",
"assets/assets/fonts/qcf2/QCF2158.ttf": "a8bd6e1887b9e5a3fd26b22a03e459ad",
"assets/assets/fonts/qcf2/QCF2016.ttf": "ad307ddd3a60ce35933d7f7b102eacb8",
"assets/assets/fonts/qcf2/QCF2545.ttf": "f71bb38499c78c4298bb76b6eb699532",
"assets/assets/fonts/qcf2/QCF2463.ttf": "f7b83b495d115cb8c3c6f5b6cf96501c",
"assets/assets/fonts/qcf2/QCF2393.ttf": "3c705763ff2c6bdf1479309837b2ddf2",
"assets/assets/fonts/qcf2/QCF2285.ttf": "34f3675ab3557204051ef2184283a506",
"assets/assets/fonts/qcf2/QCF2378.ttf": "0d57f5c15016fc8a7616b7a9a0703f6b",
"assets/assets/fonts/qcf2/QCF2319.ttf": "f158815c06b03a14ded5cdf29def9748",
"assets/assets/fonts/qcf2/QCF2237.ttf": "ddd4fdb659c016a405817c45091842c9",
"assets/assets/fonts/qcf2/QCF2157.ttf": "0b8a8d4c0d0b42f957d28307f761729e",
"assets/assets/fonts/qcf2/QCF2333.ttf": "27e1904eac79eec418426e2435ad9024",
"assets/assets/fonts/qcf2/QCF2469.ttf": "fc86363b585745060430997bf7e9b71d",
"assets/assets/fonts/qcf2/QCF2483.ttf": "f1f6ff46948417c33ee90ea19738044c",
"assets/assets/fonts/qcf2/QCF2489.ttf": "fe4dfda0954aa5053bf03953c1bf3f5d",
"assets/assets/fonts/qcf2/QCF2232.ttf": "8ca146f1ce44a6ff57f4888f9c840b32",
"assets/assets/fonts/qcf2/QCF2471.ttf": "243feba239237911c34774e6e53dfa9b",
"assets/assets/fonts/qcf2/QCF2036.ttf": "b704a54a30cf1c2e7705090a6770c8b6",
"assets/assets/fonts/qcf2/QCF2002.ttf": "fa1b35ffd330f32e23e70a0731869a54",
"assets/assets/fonts/qcf2/QCF2163.ttf": "a3e215ea04737344b3125c3f14fbc2e4",
"assets/assets/fonts/qcf2/QCF2431.ttf": "e9c32be4cd40eb86e5f862116b7e93fc",
"assets/assets/fonts/qcf2/QCF2075.ttf": "bb79a974c5fc2f89e2c5bd71d69b820d",
"assets/assets/fonts/qcf2/QCF2160.ttf": "1d63cf5ca2858ab157dd8adcc7ba7e11",
"assets/assets/fonts/qcf2/QCF2240.ttf": "86a3bde2cfb7f375c4b90b4f80337126",
"assets/assets/fonts/qcf2/QCF2506.ttf": "ad2c970f54e653299fbc04cdc3eea88f",
"assets/assets/fonts/qcf2/QCF2359.ttf": "0ec4b19eab0439cc03b33c5db2fe9797",
"assets/assets/fonts/qcf2/QCF2450.ttf": "8f719cb198bea29d6a339530b8f32db5",
"assets/assets/fonts/qcf2/QCF2406.ttf": "d783304d25f0f09d44fbf6d69758c1b8",
"assets/assets/fonts/qcf2/QCF2345.ttf": "fa03b87fb3ea9083340c2f98a6303a5c",
"assets/assets/fonts/qcf2/QCF2019.ttf": "198e1f89bff8c204a3b026aa2616026b",
"assets/assets/fonts/qcf2/QCF2349.ttf": "99572d9919c9ed149bebd2c9a8d65abf",
"assets/assets/fonts/qcf2/QCF2087.ttf": "f5a603caa06a8ac4a2dab09f224be9ea",
"assets/assets/fonts/qcf2/QCF2422.ttf": "704c8dbde89ff2ed8bfb7e5fdd43febc",
"assets/assets/fonts/qcf2/QCF2344.ttf": "42ca8f0095506d8cafcc7aedf77fa64c",
"assets/assets/fonts/qcf2/QCF2098.ttf": "40527bb5ea530488d6c809b1b0af4fb6",
"assets/assets/fonts/qcf2/QCF2273.ttf": "893e73143fef3bdc867be75c84ffdcfe",
"assets/assets/fonts/qcf2/QCF2064.ttf": "6c0dbb7053847f12de0cbbbd20490773",
"assets/assets/fonts/qcf2/QCF2258.ttf": "f3cb22f3b446a8b06ae521255ddb44cd",
"assets/assets/fonts/qcf2/QCF2307.ttf": "26db6eb022488240905e101bf9463add",
"assets/assets/fonts/qcf2/QCF2417.ttf": "de6cf899d2d47f7e4577ccfaec0c0e53",
"assets/assets/fonts/qcf2/QCF2399.ttf": "feb0a80811179cca8290f164bca2ab0a",
"assets/assets/fonts/qcf2/QCF2323.ttf": "9094d63d5b3ded44b0bf9e37ca6e83a4",
"assets/assets/fonts/qcf2/QCF2259.ttf": "013d62cc8c073773e538e29fad5ff899",
"assets/assets/fonts/qcf2/QCF2532.ttf": "87670b9867ce030c2d17cdc6cbc52dc3",
"assets/assets/fonts/qcf2/QCF2213.ttf": "0acfc5ca9f282356ff4763e983c00cc5",
"assets/assets/fonts/qcf2/QCF2368.ttf": "745c1b98e2ff8a560868fe4bc1a84b62",
"assets/assets/fonts/qcf2/QCF2083.ttf": "86f54a3bc61e2fb79618cde6e9c137c7",
"assets/assets/fonts/qcf2/QCF2412.ttf": "5ae22f22d3312f36e0a6430712bbbf01",
"assets/assets/fonts/qcf2/QCF2049.ttf": "08278bcb2fd3aca23189e3997fe722ad",
"assets/assets/fonts/qcf2/QCF2304.ttf": "03e1aba2a9273783ab95947c2b73dd16",
"assets/assets/fonts/qcf2/QCF2381.ttf": "591ad46727014328654e3e719efce948",
"assets/assets/fonts/qcf2/QCF2253.ttf": "3e248394a33cdef6fdb9c3174c5dc193",
"assets/assets/fonts/qcf2/QCF2390.ttf": "5dddbeb7b2aadef1dfe89d47fa33bc6d",
"assets/assets/fonts/qcf2/QCF2181.ttf": "90990a73fdafd2c4d02b5daf9418d761",
"assets/assets/fonts/qcf2/QCF2552.ttf": "387202e43e2b0e28d36b726b4cea7346",
"assets/assets/fonts/qcf2/QCF2154.ttf": "d33b5ac57ffb5630bfeaaada2a458dc8",
"assets/assets/fonts/qcf2/QCF2135.ttf": "85b1c9ada2d9a1f9ab1aaea7cd85b995",
"assets/assets/fonts/qcf2/QCF2115.ttf": "8ac71dc9fb6c80960c5ade1922e28705",
"assets/assets/fonts/qcf2/QCF2600.ttf": "9a6f0d3b2c4eeb1bbf20bc3011fd74eb",
"assets/assets/fonts/qcf2/QCF2161.ttf": "ec47aa8b4ea6672ece5d17a2dee4033e",
"assets/assets/fonts/qcf2/QCF2559.ttf": "4382df13ff9d0dd5b1dd1e67e0b18474",
"assets/assets/fonts/qcf2/QCF2544.ttf": "07f31033c15e79bcd1d751c9cc118875",
"assets/assets/fonts/qcf2/QCF2148.ttf": "a3067ce43f20a6a500ab93d04e8999a7",
"assets/assets/fonts/qcf2/QCF2013.ttf": "a6d21a24bec2c59512d80a1c41419684",
"assets/assets/fonts/qcf2/QCF2360.ttf": "d85aee50017cec8de2fea20d1edb8bbb",
"assets/assets/fonts/qcf2/QCF2251.ttf": "058038b8f325d9713a3e436ec6d4ecdd",
"assets/assets/fonts/qcf2/QCF2499.ttf": "00a436638bbecf78a28630a30e2a54fd",
"assets/assets/fonts/qcf2/QCF2038.ttf": "1d0f5831a0f6eaa22e7feb58b6f4806b",
"assets/assets/fonts/qcf2/QCF2296.ttf": "f146b9b223d3d32a26c87f22039d00d1",
"assets/assets/fonts/qcf2/QCF2183.ttf": "8292797bae6732435571af47d20822e9",
"assets/assets/fonts/qcf2/QCF2413.ttf": "4b934a530ab1f22275e1231b6ccdf89b",
"assets/assets/fonts/qcf2/QCF2503.ttf": "d01e4911b64723e531ba809d567e920e",
"assets/assets/fonts/qcf2/QCF2575.ttf": "d6487e57f7aa24052fb3573bdb305a38",
"assets/assets/fonts/qcf2/QCF2281.ttf": "2c6991e73859eb06e27ec6e9a9618c6e",
"assets/assets/fonts/qcf2/QCF2081.ttf": "cf0a7401cf1b4947a52be90a246e47f1",
"assets/assets/fonts/qcf2/QCF2137.ttf": "c7b9dfe64447dfd6bd9a143f44ba3329",
"assets/assets/fonts/qcf2/QCF2314.ttf": "054d46f93ca4adf7ae6553df780c1fc9",
"assets/assets/fonts/qcf2/QCF2021.ttf": "defc104ce0b0634c2417d61d536cca6d",
"assets/assets/fonts/qcf2/QCF2226.ttf": "8fcd59d21d1f1317f630d29b768a8f65",
"assets/assets/fonts/qcf2/QCF2427.ttf": "e15fa3a01aca61d297be9c373012ae5e",
"assets/assets/fonts/qcf2/QCF2195.ttf": "f3180729d45f8f63aed3773d03f6f0ea",
"assets/assets/fonts/qcf2/QCF2504.ttf": "743ed751dc84972433088487d7cbaf8a",
"assets/assets/fonts/qcf2/QCF2084.ttf": "9e5aeb902bc308bfb4e45755f4067c4e",
"assets/assets/fonts/qcf2/QCF2400.ttf": "c067ef48b4a33b1ecfcdfb7f0ae51116",
"assets/assets/fonts/qcf2/QCF2280.ttf": "43c24588ad0f0b18ff14ec52700cca30",
"assets/assets/fonts/qcf2/QCF2070.ttf": "08de613b365657defbfe5d964f5a0517",
"assets/assets/fonts/qcf2/QCF2523.ttf": "a4c0479e692147a01a888cd2c859bf4f",
"assets/assets/fonts/qcf2/QCF2508.ttf": "5b8e7586c21965f8bf95b7bbb457686e",
"assets/assets/fonts/qcf2/QCF2421.ttf": "90412668e15de290ef53d2db41f226bf",
"assets/assets/fonts/qcf2/QCF2589.ttf": "37b913606b12ff1c3ac1a5cc6be3432c",
"assets/assets/fonts/qcf2/QCF2514.ttf": "bbe2f4a36a3793af3ea37af29aee8d41",
"assets/assets/fonts/qcf2/QCF2486.ttf": "007bd3d9154f6324950a29fcfaf4872e",
"assets/assets/fonts/qcf2/QCF2338.ttf": "fbceaa04b2a3948cbf9df07f9b50df3f",
"assets/assets/fonts/qcf2/QCF2571.ttf": "adb5b4b1db781032b95b1814b11a3ce0",
"assets/assets/fonts/qcf2/QCF2538.ttf": "bf1b040dcb6d66b49359cde8feb7cd1c",
"assets/assets/fonts/qcf2/QCF2490.ttf": "96b3880c0667903b921a8c53319a3b3e",
"assets/assets/fonts/qcf2/QCF2361.ttf": "e14a950b07031e27158f879ee6295f69",
"assets/assets/fonts/qcf2/QCF2215.ttf": "7c52bbf8bcf62bc182e4dab4aa3ae2a4",
"assets/assets/fonts/qcf2/QCF2246.ttf": "1965902fe9ea7626abdacf81e57120bf",
"assets/assets/fonts/qcf2/QCF2442.ttf": "3a6b7ff5c10136acd1109df48a480246",
"assets/assets/fonts/qcf2/QCF2383.ttf": "05b160bbc84bcef5a36ae9da01a614f4",
"assets/assets/fonts/qcf2/QCF2520.ttf": "1f7374bc3e00f501032984a31ae750c9",
"assets/assets/fonts/qcf2/QCF2257.ttf": "890bb00ac774f73c6e60a78641ff9cce",
"assets/assets/fonts/qcf2/QCF2062.ttf": "fd28de24cc43bd28e8d39943e7493217",
"assets/assets/fonts/qcf2/QCF2090.ttf": "25857d6db976911b9b4ea82e384aba2d",
"assets/assets/fonts/qcf2/QCF2474.ttf": "b30104608f229ecba8621ad31fa43989",
"assets/assets/fonts/qcf2/QCF2401.ttf": "3550ed6ca465f536b1dccfc64d2befb7",
"assets/assets/fonts/qcf2/QCF2531.ttf": "e35ca0ac63a670a857ccd32583faf815",
"assets/assets/fonts/qcf2/QCF2174.ttf": "c6bb531e86cefa6f0be071e1ed9112d6",
"assets/assets/fonts/qcf2/QCF2356.ttf": "1332802175c7ca83ef2506caef9d4bd2",
"assets/assets/fonts/qcf2/QCF2260.ttf": "8aed5963206b23ac8aa17b6ddef004e5",
"assets/assets/fonts/qcf2/QCF2348.ttf": "3788553333d5abcca7be66ac089547b6",
"assets/assets/fonts/qcf2/QCF2116.ttf": "c528209f35c465e0c21af31130b2e6b7",
"assets/assets/fonts/qcf2/QCF2058.ttf": "64fd14b4f9e743890eef4f3fd52b3e1d",
"assets/assets/fonts/qcf2/QCF2086.ttf": "bcf7f18a72f123567ca7f34637849f14",
"assets/assets/fonts/qcf2/QCF2126.ttf": "03833536b5f531c2d39f539f9f4aeb7a",
"assets/assets/fonts/qcf2/QCF2250.ttf": "e3c12dbbfda5817965e136643093ab1a",
"assets/assets/fonts/qcf2/QCF2367.ttf": "e10c42d0bf017f6edab07a8288684e05",
"assets/assets/fonts/qcf2/QCF2193.ttf": "5bb23beb9272e5d6470255b1cbb26471",
"assets/assets/fonts/qcf2/QCF2551.ttf": "80cd931bb0b09adadad0ef6bbe5ef88a",
"assets/assets/fonts/qcf2/QCF2429.ttf": "f34d05e799a850af3709952ffea4dc91",
"assets/assets/fonts/qcf2/QCF2279.ttf": "baa0c829203c11724865993c556c32c1",
"assets/assets/fonts/qcf2/QCF2261.ttf": "f856964e0c968a40ff72d7c3d0f919fa",
"assets/assets/fonts/qcf2/QCF2306.ttf": "6334aef75f695e4ffdff6fd1b83a86e4",
"assets/assets/fonts/qcf2/QCF2572.ttf": "c3256a3e9a638bddde5099da91582cff",
"assets/assets/fonts/qcf2/QCF2243.ttf": "62ecbafee56fa8e6d6f08fd77e7fd5bf",
"assets/assets/fonts/qcf2/QCF2017.ttf": "90f88553d71a39842d6c76aee6095b3c",
"assets/assets/fonts/qcf2/QCF2443.ttf": "af0f6d230dda26d041b5e0f7c6116cba",
"assets/assets/fonts/qcf2/QCF2026.ttf": "81529a857bd80c752d4c4aef89a0c2a2",
"assets/assets/fonts/qcf2/QCF2025.ttf": "95a220b9ba01d9c75b5f44cbeca5a92b",
"assets/assets/fonts/qcf2/QCF2054.ttf": "f6f16ccb30b730558a9b0860214e402f",
"assets/assets/fonts/qcf2/QCF2435.ttf": "71132d2a2613c71dbf541c3e02e8930c",
"assets/assets/fonts/qcf2/QCF2282.ttf": "f910645f47fb9eace819bf638a61832e",
"assets/assets/fonts/qcf2/QCF2535.ttf": "f9e334ece31aec53e75fb04424770287",
"assets/assets/fonts/qcf2/QCF2119.ttf": "6d08cf672a14462c8a23f6fe61dff4bc",
"assets/assets/fonts/qcf2/QCF2072.ttf": "8ab4561b765ad98bf4f5e227456d43dd",
"assets/assets/fonts/qcf2/QCF2191.ttf": "8da967e78f66d56b54c376ac776e9036",
"assets/assets/fonts/qcf2/QCF2436.ttf": "868ef25ec4a938ff046926b7bc3dfe17",
"assets/assets/fonts/qcf2/QCF2113.ttf": "3d2ed52b644e8e4309c66d92299cf4b5",
"assets/assets/fonts/qcf2/QCF2554.ttf": "54040ab66ab226762c3029ff2cb51a3c",
"assets/assets/fonts/qcf2/QCF2375.ttf": "faa49dcc8bf0d154c7bf569cfa846c88",
"assets/assets/fonts/qcf2/QCF2242.ttf": "e64f28985e2d7005006625de4b6faa87",
"assets/assets/fonts/qcf2/QCF2392.ttf": "08222c3e90d12466095563af1394adbf",
"assets/assets/fonts/qcf2/QCF2001.ttf": "1976c89381c194c1471cc057a32cb5dd",
"assets/assets/fonts/qcf2/QCF2235.ttf": "62d43dfa3055f2b56a41b40abe48e455",
"assets/assets/fonts/qcf2/QCF2473.ttf": "281ff673c57cbe355bdd1f9fbd52ca95",
"assets/assets/fonts/qcf2/QCF2218.ttf": "3d428246381e5d56fddd449f98fd7f26",
"assets/assets/fonts/qcf2/QCF2088.ttf": "f63d7e6d40f74647ef465d6e8c611b9c",
"assets/assets/fonts/qcf2/QCF2063.ttf": "d686d87ee75e1fca38a103610b9850b6",
"assets/assets/fonts/qcf2/QCF2022.ttf": "4c15029a000df1c24a081d7c5c39cf82",
"assets/assets/fonts/qcf2/QCF2188.ttf": "6b5e97495a9d3188fc45f2be65da628b",
"assets/assets/fonts/qcf2/QCF2293.ttf": "4a2afc340c4878803461101aae23d063",
"assets/assets/fonts/qcf2/QCF2432.ttf": "afac521be6e0a47100800435f8c0bd95",
"assets/assets/fonts/qcf2/QCF2089.ttf": "6491ead2574b1d2ca486acc13ac89544",
"assets/assets/fonts/qcf2/QCF2010.ttf": "774896c12ff59fbf6022664f23cff297",
"assets/assets/fonts/qcf2/QCF2029.ttf": "e25cce3b187de87d53f2b25936a9991f",
"assets/assets/fonts/qcf2/QCF2522.ttf": "25e717a79ec49087bb5e0367eb25a71f",
"assets/assets/fonts/qcf2/QCF2059.ttf": "55141c5f4bc13a7658d00140700b8852",
"assets/assets/fonts/qcf2/QCF2454.ttf": "f1882f57b309dc050670bb0d17a49615",
"assets/assets/fonts/qcf2/QCF2145.ttf": "13a7beaa351e85407b17b830c3616f6b",
"assets/assets/fonts/qcf2/QCF2169.ttf": "2590ee9c05b83788b98989b5015df620",
"assets/assets/fonts/qcf2/QCF2437.ttf": "78f6437918ed34aa67ea174a573c349e",
"assets/assets/fonts/qcf2/QCF2085.ttf": "0ded7c1c355fef0e5a5fa304fddcd055",
"assets/assets/fonts/qcf2/QCF2599.ttf": "1ddf52777e0e536b109f0cc997476270",
"assets/assets/fonts/qcf2/QCF2516.ttf": "0d39098815a46960c06b114c18af7ddb",
"assets/assets/fonts/qcf2/QCF2096.ttf": "4dd78301811fea6ca6219ffaf7d5b9d3",
"assets/assets/fonts/qcf2/QCF2411.ttf": "5a99fe5c6ca9432b948d5704ec9c61dc",
"assets/assets/fonts/qcf2/QCF2385.ttf": "ddbb15d2e4e0d3bb6d276ac4379c7624",
"assets/assets/fonts/qcf2/QCF2073.ttf": "51ee65bbe0b1a0780c5b8c7df63aa9cd",
"assets/assets/fonts/qcf2/QCF2228.ttf": "fc2336e39eb2c2a50d70a3ca824b5dc7",
"assets/assets/fonts/qcf2/QCF2446.ttf": "e9b15f149704385709a295057fc250a5",
"assets/assets/fonts/qcf2/QCF2205.ttf": "5641e8d476217f2a27ae942f0f941a08",
"assets/assets/fonts/qcf2/QCF2475.ttf": "4978d93f8f38d8a93dbb3f9b0972e4ee",
"assets/assets/fonts/qcf2/QCF2305.ttf": "e474a9d04b1396860b3023d630ea11b0",
"assets/assets/fonts/qcf2/QCF2024.ttf": "d37a5ce2032ebe2adc448d5430b743fd",
"assets/assets/fonts/qcf2/QCF2452.ttf": "5b41a383093132f38e464b371dcb3de6",
"assets/assets/fonts/qcf2/QCF2194.ttf": "b99b11af47dff0ba855cc14ea3aee03c",
"assets/assets/fonts/qcf2/QCF2363.ttf": "67db5c65310cfc8d599fea72545f098d",
"assets/assets/fonts/qcf2/QCF2179.ttf": "6ed82433c7b01a33f0d9f96ce2925e90",
"assets/assets/fonts/qcf2/QCF2377.ttf": "5e007570f3d89401df55b4f9b4cbee61",
"assets/assets/fonts/qcf2/QCF2278.ttf": "e978b9d48457586d7ae59a38ce1e93d8",
"assets/assets/fonts/qcf2/QCF2102.ttf": "468542610843a0cb647600f8e4876cbf",
"assets/assets/fonts/qcf2/QCF2292.ttf": "061bc4550612438e26c20e304b350187",
"assets/assets/fonts/qcf2/QCF2564.ttf": "f68dfb9afd35c3d38061cf651d38b225",
"assets/assets/fonts/qcf2/QCF2034.ttf": "c27eceb248b169e241cbf2ab16dfd364",
"assets/assets/fonts/qcf2/QCF2445.ttf": "5e0d169455657a5f5d06b11bc62256c4",
"assets/assets/fonts/qcf2/QCF2140.ttf": "80a7b0269f895cc8d6db039d88cb5182",
"assets/assets/fonts/qcf2/QCF2023.ttf": "1dbefd37694d0fa62ba61dfb0ec0c4da",
"assets/assets/fonts/qcf2/QCF2120.ttf": "e4bd526f987497285428f513153b2c07",
"assets/assets/fonts/qcf2/QCF2066.ttf": "4b8c3fcad04285f956575b7a679e6bf7",
"assets/assets/fonts/qcf2/QCF2207.ttf": "19459f548a8b0a8812c0f4b2e7286c30",
"assets/assets/fonts/qcf2/QCF2568.ttf": "2cd2ed8129a82b81dca569e65ede3f60",
"assets/assets/fonts/qcf2/QCF2569.ttf": "c55191323824a9e8d1892b574b6e9f75",
"assets/assets/fonts/qcf2/QCF2461.ttf": "625eb1a9b1e8c89b6105d3f32ef32d1d",
"assets/assets/fonts/qcf2/QCF2357.ttf": "b0934f1b638e1f91808145f29459d0c1",
"assets/assets/fonts/qcf2/QCF2138.ttf": "9838a0b693751cf3b39bb1bc7a8879a5",
"assets/assets/fonts/qcf2/QCF2144.ttf": "745b428ea57c3577d6e007d7cc3b1875",
"assets/assets/fonts/qcf2/QCF2231.ttf": "1b9d6ca9e48bae2145961c8b0f23bc6e",
"assets/assets/fonts/qcf2/QCF2440.ttf": "8d00a7d1cf7f6c7bc2d84493306ef92d",
"assets/assets/fonts/qcf2/QCF2570.ttf": "af5da49567d35398191e5dec3a0fd2bd",
"assets/assets/fonts/qcf2/QCF2121.ttf": "56b4912d9c9ce9f75f77928df2852356",
"assets/assets/fonts/qcf2/QCF2353.ttf": "48b7f25d5aedb846fd4b879472c324f6",
"assets/assets/fonts/qcf2/QCF2477.ttf": "775778622357da2c3ea066b4e5469ca5",
"assets/assets/fonts/qcf2/QCF2134.ttf": "a9c07f1d206d26fc44624a9863a9ced3",
"assets/assets/fonts/qcf2/QCF2495.ttf": "f040ad27ad7cfb86fc2016cc5aa1a68c",
"assets/assets/fonts/qcf2/QCF2573.ttf": "9eacab8eef3aa681062716141b72c5db",
"assets/assets/fonts/qcf2/QCF2178.ttf": "97d0af96ff6c785798aede87fa54fdc1",
"assets/assets/fonts/qcf2/QCF2028.ttf": "41ecb5fc2d1b2e9652f6f8d06b6526fb",
"assets/assets/fonts/qcf2/QCF2044.ttf": "b093d4e6463b22fc64f58c559147eee2",
"assets/assets/fonts/qcf2/QCF2101.ttf": "cb264c02d7f4e9c7f3d047624bb80a02",
"assets/assets/fonts/qcf2/QCF2048.ttf": "ace5a0d8ce49ece29bba50b83b957327",
"assets/assets/fonts/qcf2/QCF2284.ttf": "52a97bc45030163ddfe416a7e76b3c89",
"assets/assets/fonts/qcf2/QCF2124.ttf": "0056903b4a4a8130db09a95b462b2a22",
"assets/assets/fonts/qcf2/QCF2549.ttf": "24110266144ada83541e4fd8acea50e4",
"assets/assets/fonts/qcf2/QCF2153.ttf": "aa6881a9f5479015cf41459d76a507b3",
"assets/assets/fonts/qcf2/QCF2556.ttf": "7d8795ebb76d36522ba848e4b1580391",
"assets/assets/fonts/qcf2/QCF2212.ttf": "35cff1eae663b688ae6d104c0960b302",
"assets/assets/fonts/qcf2/QCF2587.ttf": "331bb252fd1cd9eeef36232c4e1ead96",
"assets/assets/fonts/qcf2/QCF2186.ttf": "b32a4dbbc35231f47acec3ee9fa482cc",
"assets/assets/fonts/qcf2/QCF2547.ttf": "45dca91033e14310d013c03302459ab9",
"assets/assets/fonts/qcf2/QCF2497.ttf": "0059e19d59ac0e1af04589e60776fe87",
"assets/assets/fonts/qcf2/QCF2245.ttf": "1187ff0b7bf0d571254a98e368230d92",
"assets/assets/fonts/qcf2/QCF2380.ttf": "33b87e449513e9f004ae9caa51a72f97",
"assets/assets/fonts/qcf2/QCF2122.ttf": "e5d1b2c20cf39115b88d2eda60fae6fa",
"assets/assets/fonts/qcf2/QCF2326.ttf": "09b77e934b45c947b67b846249a375f9",
"assets/assets/fonts/qcf2/QCF2526.ttf": "58bed6174d5e1e1248666f7806dcfb0c",
"assets/assets/fonts/qcf2/QCF2371.ttf": "7c149005cf0e0132c00aaed1f0a7729a",
"assets/assets/fonts/qcf2/QCF2146.ttf": "850e3ee848edfc96df66b1717207f397",
"assets/assets/fonts/qcf2/QCF2167.ttf": "5820237e8b527b5d81ee24e518732018",
"assets/assets/fonts/qcf2/QCF2588.ttf": "346ba8c1414c78b3e27a38a581f4da83",
"assets/assets/fonts/qcf2/QCF2265.ttf": "a44d4807c6e4506ee956d133419902f0",
"assets/assets/fonts/qcf2/QCF2487.ttf": "4736ea188601ca8f5387909197faf86b",
"assets/assets/fonts/qcf2/QCF2092.ttf": "3195a8396f6c0a93d598c8e6ccfa90a3",
"assets/assets/fonts/qcf2/QCF2409.ttf": "e72dddbacd42bb149c99122a09b8d7f6",
"assets/assets/fonts/qcf2/QCF2311.ttf": "25e62b206bdd4a1dac938316ec9e28e9",
"assets/assets/fonts/qcf2/QCF2389.ttf": "3c815082a28a98a62aaeea3331ded1e5",
"assets/assets/fonts/qcf2/QCF2458.ttf": "b5c1e858c9cf1de020d982f42fac1b04",
"assets/assets/fonts/qcf2/QCF2136.ttf": "d5227ae82efb74f01d385a94f147c755",
"assets/assets/fonts/qcf2/QCF2332.ttf": "76a139be639754c45077f67a17c243c3",
"assets/assets/fonts/qcf2/QCF2379.ttf": "bf005bcb902bf94b31b110d9c9ad6e0b",
"assets/assets/fonts/qcf2/QCF2221.ttf": "2c5400e3173bb9ab7ae17203d911c52f",
"assets/assets/fonts/qcf2/QCF2340.ttf": "cdf5ce8c9c6a212d2fd05d20358b0f2b",
"assets/assets/fonts/qcf2/QCF2397.ttf": "1d2a40ea0b8f8fd67cacd0fbe07bb0ae",
"assets/assets/fonts/qcf2/QCF2476.ttf": "3a95ed624a0028a261cbc904cd733fae",
"assets/assets/fonts/qcf2/QCF2127.ttf": "1d78abb6074a3be211f83377e9cc52cd",
"assets/assets/fonts/qcf2/QCF2455.ttf": "26977c7e8f3d3cdfb3d26ee5a437ffcb",
"assets/assets/fonts/qcf2/QCF2032.ttf": "5d22c9ea5be215ab7c67325261ab2bed",
"assets/assets/fonts/qcf2/QCF2468.ttf": "9544fc46a6380d1465a4e0adb04af8b4",
"assets/assets/fonts/qcf2/QCF2416.ttf": "4c5eee1606f048203f8f5bbcbee95118",
"assets/assets/fonts/qcf2/QCF2581.ttf": "dce08369c98ddf522007996437a6337f",
"assets/assets/fonts/qcf2/QCF2596.ttf": "304b0d994d7732b2c22cd4b87cfffe68",
"assets/assets/fonts/qcf2/QCF2478.ttf": "445ef28d8a3e193c62c9cc0648351ad2",
"assets/assets/fonts/qcf2/QCF2217.ttf": "c40a63d4629b05f8200784f8f3d04f78",
"assets/assets/fonts/qcf2/QCF2428.ttf": "2e2d70329ecb337731a078c548c3560d",
"assets/assets/fonts/qcf2/QCF2060.ttf": "76015da4f6e732164c14c66727f3185a",
"assets/assets/fonts/qcf2/QCF2131.ttf": "6fa49f73c897f3e8fc5952a68325ab63",
"assets/assets/fonts/qcf2/QCF2014.ttf": "8883d0883877e27d6e9a08238412b12a",
"assets/assets/fonts/qcf2/QCF2310.ttf": "fc444e11cc3217dafc5048c095e51e89",
"assets/assets/fonts/qcf2/QCF2143.ttf": "4d27fb505063489639b1d72f73528697",
"assets/assets/fonts/qcf2/QCF2425.ttf": "24a8cc85dd9cb0a78f7943c82b38cd3c",
"assets/assets/fonts/qcf2/QCF2388.ttf": "a656ff585c95e5425dc7a94c56e5902c",
"assets/assets/fonts/qcf2/QCF2550.ttf": "569159b3f2e39337cd3bab1208b7169f",
"assets/assets/fonts/qcf2/QCF2470.ttf": "7bc179c2d68d0967a97a67304034a812",
"assets/assets/fonts/qcf2/QCF2005.ttf": "07768383c36cc0efedeb86e9778fb634",
"assets/assets/fonts/qcf2/QCF2465.ttf": "5562ea20ca1cbf98a0e57cace225972f",
"assets/assets/fonts/qcf2/QCF2152.ttf": "82621547bc8ac93ae0d9a7c711e1d089",
"assets/assets/fonts/qcf2/QCF2485.ttf": "2b9ebad25cfee8634f2736d73d964d49",
"assets/assets/fonts/qcf2/QCF2529.ttf": "c8aefc863ac8ea1dafb4c4ca7569eae0",
"assets/assets/fonts/qcf2/QCF2536.ttf": "adb9d14194ef829639f20d0fa6ec5269",
"assets/assets/fonts/qcf2/QCF2320.ttf": "71f8ad3d1381d66ce6963b5cba8b3f87",
"assets/assets/fonts/qcf2/QCF2230.ttf": "c1862a549a7b856ddada5e1d299512a7",
"assets/assets/fonts/qcf2/QCF2387.ttf": "1fb0113ef0de050102c9f43f52dfbcbc",
"assets/assets/fonts/qcf2/QCF2147.ttf": "5cecb1049e3529ecc278b17f3a31a71b",
"assets/assets/fonts/qcf2/QCF2457.ttf": "8ab715ab2c7c838144a66ba812f53a8e",
"assets/assets/fonts/qcf2/QCF2256.ttf": "077e51a5c3ce4a0f1e43e613c5e7954b",
"assets/assets/fonts/Amiri-Bold.ttf": "9d358a17fee722a979ee2f314e342937",
"assets/assets/fonts/UthmanicHafs.ttf": "18de60cc94623c2ebdcb30b17bdb34ad",
"assets/fonts/MaterialIcons-Regular.otf": "91bc6a5745302e8349f020296947f4ec",
"assets/AssetManifest.bin.json": "e4fcfb0a71e9a48dc287c7954386f4c4",
"assets/packages/wakelock_plus/assets/no_sleep.js": "7748a45cd593f33280669b29c2c8919a",
"assets/FontManifest.json": "3c610c37e2b41115641f25f4347aa8ae",
"assets/AssetManifest.bin": "ecbc759997b817ad96cb9e8b6b0ab0cc",
"assets/NOTICES": "64d0cceac8fde491aee35fe77b260b58",
"assets/AssetManifest.json": "e97c3fe47496250679372bd5cb0ec913",
"flutter.js": "f393d3c16b631f36852323de8e583132",
"main.dart.js": "a5c34256c15b83ca1a4ba5c5a770694d",
"index.html": "3e6b7f8092ed6679dae6f4c63824fa35",
"/": "3e6b7f8092ed6679dae6f4c63824fa35",
"icons/Icon-maskable-192.png": "60742381c2c1440beb47a07ef8f3d3b8",
"icons/apple-touch-icon.png": "e0d6a46acc20e0bf320bf054e1344bd0",
"icons/Icon-192.png": "9abea24a5e20e8ecab72086e6802cb47",
"icons/Icon-maskable-512.png": "9384be8ffc47619378d822d26ccafb57",
"icons/Icon-512.png": "7eb573c404e5a01bb7012bea3737df31",
"favicon.png": "9d1e46c7fe86f2cd42a37be255cf4d78",
"flutter_bootstrap.js": "6e6bf44aa6c4b3b79c8debc169104e4e",
"canvaskit/skwasm.worker.js": "89990e8c92bcb123999aa81f7e203b1c",
"canvaskit/canvaskit.js.symbols": "48c83a2ce573d9692e8d970e288d75f7",
"canvaskit/canvaskit.wasm": "1f237a213d7370cf95f443d896176460",
"canvaskit/skwasm.js.symbols": "262f4827a1317abb59d71d6c587a93e2",
"canvaskit/skwasm.wasm": "9f0c0c02b82a910d12ce0543ec130e60",
"canvaskit/skwasm.js": "694fda5704053957c2594de355805228",
"canvaskit/chromium/canvaskit.js.symbols": "a012ed99ccba193cf96bb2643003f6fc",
"canvaskit/chromium/canvaskit.wasm": "b1ac05b29c127d86df4bcfbf50dd902a",
"canvaskit/chromium/canvaskit.js": "671c6b4f8fcc199dcc551c7bb125f239",
"canvaskit/canvaskit.js": "66177750aff65a66cb07bb44b8c6422b",
"manifest.json": "3aa1553220e3b2913d5675cd170698bb"};
// The application shell files that are downloaded before a service worker can
// start.
const CORE = ["main.dart.js",
"index.html",
"flutter_bootstrap.js",
"assets/AssetManifest.bin.json",
"assets/FontManifest.json"];

// During install, the TEMP cache is populated with the application shell files.
self.addEventListener("install", (event) => {
  self.skipWaiting();
  return event.waitUntil(
    caches.open(TEMP).then((cache) => {
      return cache.addAll(
        CORE.map((value) => new Request(value, {'cache': 'reload'})));
    })
  );
});
// During activate, the cache is populated with the temp files downloaded in
// install. If this service worker is upgrading from one with a saved
// MANIFEST, then use this to retain unchanged resource files.
self.addEventListener("activate", function(event) {
  return event.waitUntil(async function() {
    try {
      var contentCache = await caches.open(CACHE_NAME);
      var tempCache = await caches.open(TEMP);
      var manifestCache = await caches.open(MANIFEST);
      var manifest = await manifestCache.match('manifest');
      // When there is no prior manifest, clear the entire cache.
      if (!manifest) {
        await caches.delete(CACHE_NAME);
        contentCache = await caches.open(CACHE_NAME);
        for (var request of await tempCache.keys()) {
          var response = await tempCache.match(request);
          await contentCache.put(request, response);
        }
        await caches.delete(TEMP);
        // Save the manifest to make future upgrades efficient.
        await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
        // Claim client to enable caching on first launch
        self.clients.claim();
        return;
      }
      var oldManifest = await manifest.json();
      var origin = self.location.origin;
      for (var request of await contentCache.keys()) {
        var key = request.url.substring(origin.length + 1);
        if (key == "") {
          key = "/";
        }
        // If a resource from the old manifest is not in the new cache, or if
        // the MD5 sum has changed, delete it. Otherwise the resource is left
        // in the cache and can be reused by the new service worker.
        if (!RESOURCES[key] || RESOURCES[key] != oldManifest[key]) {
          await contentCache.delete(request);
        }
      }
      // Populate the cache with the app shell TEMP files, potentially overwriting
      // cache files preserved above.
      for (var request of await tempCache.keys()) {
        var response = await tempCache.match(request);
        await contentCache.put(request, response);
      }
      await caches.delete(TEMP);
      // Save the manifest to make future upgrades efficient.
      await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
      // Claim client to enable caching on first launch
      self.clients.claim();
      return;
    } catch (err) {
      // On an unhandled exception the state of the cache cannot be guaranteed.
      console.error('Failed to upgrade service worker: ' + err);
      await caches.delete(CACHE_NAME);
      await caches.delete(TEMP);
      await caches.delete(MANIFEST);
    }
  }());
});
// The fetch handler redirects requests for RESOURCE files to the service
// worker cache.
self.addEventListener("fetch", (event) => {
  if (event.request.method !== 'GET') {
    return;
  }
  var origin = self.location.origin;
  var key = event.request.url.substring(origin.length + 1);
  // Redirect URLs to the index.html
  if (key.indexOf('?v=') != -1) {
    key = key.split('?v=')[0];
  }
  if (event.request.url == origin || event.request.url.startsWith(origin + '/#') || key == '') {
    key = '/';
  }
  // If the URL is not the RESOURCE list then return to signal that the
  // browser should take over.
  if (!RESOURCES[key]) {
    return;
  }
  // If the URL is the index.html, perform an online-first request.
  if (key == '/') {
    return onlineFirst(event);
  }
  event.respondWith(caches.open(CACHE_NAME)
    .then((cache) =>  {
      return cache.match(event.request).then((response) => {
        // Either respond with the cached resource, or perform a fetch and
        // lazily populate the cache only if the resource was successfully fetched.
        return response || fetch(event.request).then((response) => {
          if (response && Boolean(response.ok)) {
            cache.put(event.request, response.clone());
          }
          return response;
        });
      })
    })
  );
});
self.addEventListener('message', (event) => {
  // SkipWaiting can be used to immediately activate a waiting service worker.
  // This will also require a page refresh triggered by the main worker.
  if (event.data === 'skipWaiting') {
    self.skipWaiting();
    return;
  }
  if (event.data === 'downloadOffline') {
    downloadOffline();
    return;
  }
});
// Download offline will check the RESOURCES for all files not in the cache
// and populate them.
async function downloadOffline() {
  var resources = [];
  var contentCache = await caches.open(CACHE_NAME);
  var currentContent = {};
  for (var request of await contentCache.keys()) {
    var key = request.url.substring(origin.length + 1);
    if (key == "") {
      key = "/";
    }
    currentContent[key] = true;
  }
  for (var resourceKey of Object.keys(RESOURCES)) {
    if (!currentContent[resourceKey]) {
      resources.push(resourceKey);
    }
  }
  return contentCache.addAll(resources);
}
// Attempt to download the resource online before falling back to
// the offline cache.
function onlineFirst(event) {
  return event.respondWith(
    fetch(event.request).then((response) => {
      return caches.open(CACHE_NAME).then((cache) => {
        cache.put(event.request, response.clone());
        return response;
      });
    }).catch((error) => {
      return caches.open(CACHE_NAME).then((cache) => {
        return cache.match(event.request).then((response) => {
          if (response != null) {
            return response;
          }
          throw error;
        });
      });
    })
  );
}
