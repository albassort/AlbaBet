<script>
  //TODO: STYLE SHEET WORKS UP TO 220%. MAKE 300% COMPLIANT

  import InputText from './constituent/InputText.svelte';
  import InputNumber from './constituent/InputNumber.svelte';
  import CheckBox from './constituent/CheckBox.svelte';
  import BTC from '@assets/btc.png';
  import InputTextCriteria from './constituent/InputTextCriteria.svelte';
  import { onMount } from 'svelte';
  import { fly, fade, scale } from 'svelte/transition';
  import zipcodes from 'zipcodes';
  import { callAPIGet, callAPIPost, setToken } from '@app/lib/consts';
  console.log(zipcodes.lookup('11237'));
  function stringContainsInvalidCharacters(text) {
    const regex = /^[A-Za-z0-9-_]+$/;
    return regex.test(text);
  }
  function testForSpecialCharacter(text) {
    const regex = /[$&+,:;=?@#|'<>.^*()%!-]/;
    return regex.test(text);
  }
  function testForNumbers(text) {
    const regex = /[0-9]/;
    return regex.test(text);
  }
  function emailValidation(text) {
    const regex = /^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$/;
    return regex.test(text);
  }

  async function verify(type, text) {
    const endpoint = 'taken';
    const params = new URLSearchParams();
    params.append('type', type);
    params.append('val', text);
    const fullEndpoint = endpoint + '?' + params.toString();
    let resp = await callAPIGet(fullEndpoint);
    console.log(fullEndpoint);
    console.log(resp);
    if (resp != null) {
      return !resp.body;
    } else {
      return false;
    }
  }
  let criteriaUserName = {
    valid: false,
    options: [
      {
        text: 'Name must be between 3 and 24 characters!',
        result: false,
        func: (text) => {
          return text.length >= 3 && 36 > text.length;
        },
      },
      {
        text: 'Name must be unique!',
        result: false,
        func: (text) => {
          return text.length >= 3 && 36 > text.length;
        },
      },
      {
        text: 'Name must only contain ascii, A-Z, a-z, 0-9, -, and, _!',
        result: false,
        func: (text) => {
          return stringContainsInvalidCharacters(text);
        },
      },
    ],

    onAllValid: {
      text: 'Username must be unique!',
      result: false,
      func: async (text) => {
        return await verify('username', text);
      },
    },
  };
  let criteriaDisplayName = {
    valid: false,
    options: [
      {
        text: 'Name must be between 3 and 24 characters!',
        result: false,
        func: (text) => {
          return text.length >= 2 && 36 > text.length;
        },
      },
      {
        text: 'Name must only contain ascii, A-Z, a-z, 0-9, -, and, _!',
        result: false,
        func: (text) => {
          return stringContainsInvalidCharacters(text);
        },
      },
    ],
    onAllValid: {
      text: 'DisplayName must be unique!',
      result: false,
      func: async (text) => {
        return await verify('displayname', text);
      },
    },
  };
  let criteriaPassword = {
    valid: false,
    options: [
      {
        text: 'Name must be between 8 and 36 characters!',
        result: false,
        func: (text) => {
          return text.length >= 9 && 36 > text.length;
        },
      },
      {
        text: 'Password must contain special characters: *, ^, &, +, etc',
        result: false,
        func: (text) => {
          return testForSpecialCharacter(text);
        },
      },
      {
        text: 'Password must contain numbers!',
        result: false,
        func: (text) => {
          return testForNumbers(text);
        },
      },
    ],
  };
  let emailCriteria = {
    valid: false,
    options: [
      {
        text: 'Email must be valid!',
        result: false,
        func: (text) => {
          return emailValidation(text);
        },
      },
    ],
    onAllValid: {
      text: 'Email must be unique!',
      result: false,
      func: async (text) => {
        return await verify('email', text);
      },
    },
  };

  let criteriaPasswordConfirm = {
    valid: false,
    options: [
      {
        text: 'Name must be between 8 and 36 characters!',
        result: false,
        func: (text) => {
          return text.length >= 9 && 36 > text.length;
        },
      },
      {
        text: 'Password must contain special characters: *, ^, &, +, etc',
        result: false,
        func: (text) => {
          return testForSpecialCharacter(text);
        },
      },
      {
        text: 'Password must contain numbers!',
        result: false,
        func: (text) => {
          return testForNumbers(text);
        },
      },
      {
        text: 'Passwords must be equal!',
        result: false,
        func: (text) => {
          console.log(text);
          console.log(loginData.password);
          console.log(loginData);
          console.log(text == loginData.password);
          return text == loginData.password;
        },
      },
    ],
  };
  let formData = {
    providePersonalInfo: false,
    zipcode: '',
    state: '',
    city: '',
    address: '',
    country: 'US',
  };
  let loginData = {
    username: '',
    displayName: '',
    email: '',
    password: '',
  };

  let zipcode = '';
  let state = '';
  let city = '';
  function doZipStuff(zipcode) {
    console.log(criteria);
    if (!(formData.country == 'US')) {
      console.log(`lol ${formData.country} ${formData.country == 'US'}`);
      return;
    }
    if (zipcode.length >= 5) {
      let zipData = zipcodes.lookup(zipcode);
      if (zipData == undefined) {
        formData.city = 'invalid-zip';
        formData.state = 'invalid-zip';
      } else {
        formData.city = zipData.city;
        formData.state = zipData.state;
      }
    } else {
      formData.state = '';
      formData.city = '';
    }
  }

  let criteria = [criteriaUserName, criteriaDisplayName, criteriaPassword, emailCriteria];
  let isAllValid = false;
  let passwordConfirm;
  function allValid(valid) {
    console.log(valid);
    console.log(criteria);
    isAllValid = criteria.every((x) => x.valid);
  }
  $: doZipStuff(formData.zipcode);
  $: allValid(loginData);
</script>

<div id="container">
  <b>Signup With Email</b>
  <form id="submitty">
    <InputTextCriteria
      bind:text={loginData.username}
      required={true}
      criteria={criteriaUserName}
      placeholder="Username"
    />
    <InputTextCriteria
      bind:text={loginData.displayName}
      required={true}
      criteria={criteriaDisplayName}
      placeholder="Display Name"
    />
    <div class="horizontal">
      <div>
        <InputTextCriteria
          bind:text={loginData.password}
          autocomplete="password"
          required={true}
          password={true}
          criteria={criteriaPassword}
          placeholder="Password"
        />
      </div>
      <div>
        <InputTextCriteria
          bind:text={passwordConfirm}
          autocomplete="password"
          type="password"
          required={true}
          password={true}
          criteria={criteriaPasswordConfirm}
          placeholder="Confirm Password"
        />
      </div>
    </div>

    <InputTextCriteria
      bind:text={loginData.email}
      type="email"
      required={true}
      autocomplete="email"
      criteria={emailCriteria}
      placeholder="Email"
    />

    <div class="mid-break" />
    <div style="margin-bottom: 1vw">
      <small
        >In order to withdrawal Gems, you must provide identification and proof of residency.
      </small>
      <br />
      <small>Would you like to provide your personal information now, or later?</small>
    </div>
    <div class="horizontal-check">
      <CheckBox bind:checked={formData.providePersonalInfo} checkBoxLabel="Provide Info Now" />
    </div>
    <select bind:value={formData.country} id="countrypick" placeholder="" data-live-search="true">
      <option value="Afghanistan" data-code="AF">Afghanistan</option>
      <option value="Åland Islands" data-code="AX">Åland Islands</option>
      <option value="Albania" data-code="AL">Albania</option>
      <option value="Algeria" data-code="DZ">Algeria</option>
      <option value="American Samoa" data-code="AS">American Samoa</option>
      <option value="Andorra" data-code="AD">Andorra</option>
      <option value="Angola" data-code="AO">Angola</option>
      <option value="Anguilla" data-code="AI">Anguilla</option>
      <option value="Antarctica" data-code="AQ">Antarctica</option>
      <option value="Antigua and Barbuda" data-code="AG">Antigua and Barbuda</option>
      <option value="Argentina" data-code="AR">Argentina</option>
      <option value="Armenia" data-code="AM">Armenia</option>
      <option value="Aruba" data-code="AW">Aruba</option>
      <option value="Australia" data-code="AU">Australia</option>
      <option value="Austria" data-code="AT">Austria</option>
      <option value="Azerbaijan" data-code="AZ">Azerbaijan</option>
      <option value="Bahamas" data-code="BS">Bahamas</option>
      <option value="Bahrain" data-code="BH">Bahrain</option>
      <option value="Bangladesh" data-code="BD">Bangladesh</option>
      <option value="Barbados" data-code="BB">Barbados</option>
      <option value="Belarus" data-code="BY">Belarus</option>
      <option value="Belgium" data-code="BE">Belgium</option>
      <option value="Belize" data-code="BZ">Belize</option>
      <option value="Benin" data-code="BJ">Benin</option>
      <option value="Bermuda" data-code="BM">Bermuda</option>
      <option value="Bhutan" data-code="BT">Bhutan</option>
      <option value="Bolivia" data-code="BO">Bolivia</option>
      <option value="Bonaire, Sint Eustatius and Saba" data-code="BQ"
        >Bonaire, Sint Eustatius and Saba</option
      > <option value="Bosnia and Herzegovina" data-code="BA">Bosnia and Herzegovina</option>
      <option value="Botswana" data-code="BW">Botswana</option>
      <option value="Bouvet Island" data-code="BV">Bouvet Island</option>
      <option value="Brazil" data-code="BR">Brazil</option>
      <option value="British Indian Ocean Territory" data-code="IO"
        >British Indian Ocean Territory</option
      > <option value="Brunei Darussalam" data-code="BN">Brunei Darussalam</option>
      <option value="Bulgaria" data-code="BG">Bulgaria</option>
      <option value="Burkina Faso" data-code="BF">Burkina Faso</option>
      <option value="Burundi" data-code="BI">Burundi</option>
      <option value="Cambodia" data-code="KH">Cambodia</option>
      <option value="Cameroon" data-code="CM">Cameroon</option>
      <option value="Canada" data-code="CA">Canada</option>
      <option value="Cape Verde" data-code="CV">Cape Verde</option>
      <option value="Cayman Islands" data-code="KY">Cayman Islands</option>
      <option value="Central African Republic" data-code="CF">Central African Republic</option>
      <option value="Chad" data-code="TD">Chad</option>
      <option value="Chile" data-code="CL">Chile</option>
      <option value="China" data-code="CN">China</option>
      <option value="Christmas Island" data-code="CX">Christmas Island</option>
      <option value="Cocos (Keeling) Islands" data-code="CC">Cocos (Keeling) Islands</option>
      <option value="Colombia" data-code="CO">Colombia</option>
      <option value="Comoros" data-code="KM">Comoros</option>
      <option value="Congo" data-code="CG">Congo</option>
      <option value="Congo, Democratic Republic of the" data-code="CD"
        >Congo, Democratic Republic of the</option
      > <option value="Cook Islands" data-code="CK">Cook Islands</option>
      <option value="Costa Rica" data-code="CR">Costa Rica</option>
      <option value="Croatia" data-code="HR">Croatia</option>
      <option value="Cuba" data-code="CU">Cuba</option>
      <option value="Curaçao" data-code="CW">Curaçao</option>
      <option value="Cyprus" data-code="CY">Cyprus</option>
      <option value="Czech Republic" data-code="CZ">Czech Republic</option>
      <option value="Denmark" data-code="DK">Denmark</option>
      <option value="Djibouti" data-code="DJ">Djibouti</option>
      <option value="Dominica" data-code="DM">Dominica</option>
      <option value="Dominican Republic" data-code="DO">Dominican Republic</option>
      <option value="Ecuador" data-code="EC">Ecuador</option>
      <option value="Egypt" data-code="EG">Egypt</option>
      <option value="El Salvador" data-code="SV">El Salvador</option>
      <option value="Equatorial Guinea" data-code="GQ">Equatorial Guinea</option>
      <option value="Eritrea" data-code="ER">Eritrea</option>
      <option value="Estonia" data-code="EE">Estonia</option>
      <option value="Eswatini" data-code="SZ">Eswatini</option>
      <option value="Ethiopia" data-code="ET">Ethiopia</option>
      <option value="Falkland Islands (Malvinas)" data-code="FK">Falkland Islands (Malvinas)</option
      >
      <option value="Faroe Islands" data-code="FO">Faroe Islands</option>
      <option value="Fiji" data-code="FJ">Fiji</option>
      <option value="Finland" data-code="FI">Finland</option>
      <option value="France" data-code="FR">France</option>
      <option value="French Guiana" data-code="GF">French Guiana</option>
      <option value="French Polynesia" data-code="PF">French Polynesia</option>
      <option value="French Southern Territories" data-code="TF">French Southern Territories</option
      >
      <option value="Gabon" data-code="GA">Gabon</option>
      <option value="Gambia" data-code="GM">Gambia</option>
      <option value="Georgia" data-code="GE">Georgia</option>
      <option value="Germany" data-code="DE">Germany</option>
      <option value="Ghana" data-code="GH">Ghana</option>
      <option value="Gibraltar" data-code="GI">Gibraltar</option>
      <option value="Greece" data-code="GR">Greece</option>
      <option value="Greenland" data-code="GL">Greenland</option>
      <option value="Grenada" data-code="GD">Grenada</option>
      <option value="Guadeloupe" data-code="GP">Guadeloupe</option>
      <option value="Guam" data-code="GU">Guam</option>
      <option value="Guatemala" data-code="GT">Guatemala</option>
      <option value="Guernsey" data-code="GG">Guernsey</option>
      <option value="Guinea" data-code="GN">Guinea</option>
      <option value="Guinea-Bissau" data-code="GW">Guinea-Bissau</option>
      <option value="Guyana" data-code="GY">Guyana</option>
      <option value="Haiti" data-code="HT">Haiti</option>
      <option value="Heard Island and McDonald Islands" data-code="HM"
        >Heard Island and McDonald Islands</option
      > <option value="Honduras" data-code="HN">Honduras</option>
      <option value="Hong Kong" data-code="HK">Hong Kong</option>
      <option value="Hungary" data-code="HU">Hungary</option>
      <option value="Iceland" data-code="IS">Iceland</option>
      <option value="India" data-code="IN">India</option>
      <option value="Indonesia" data-code="ID">Indonesia</option>
      <option value="Iran" data-code="IR">Iran</option>
      <option value="Iraq" data-code="IQ">Iraq</option>
      <option value="Ireland" data-code="IE">Ireland</option>
      <option value="Isle of Man" data-code="IM">Isle of Man</option>
      <option value="Israel" data-code="IL">Israel</option>
      <option value="Italy" data-code="IT">Italy</option>
      <option value="Jamaica" data-code="JM">Jamaica</option>
      <option value="Jersey" data-code="JE">Jersey</option>
      <option value="Jordan" data-code="JO">Jordan</option>
      <option value="Kazakhstan" data-code="KZ">Kazakhstan</option>
      <option value="Kenya" data-code="KE">Kenya</option>
      <option value="Kiribati" data-code="KI">Kiribati</option>
      <option value="Korea, Democratic People’s Republic of" data-code="KP"
        >Korea, Democratic People’s Republic of</option
      > <option value="Korea, Republic of" data-code="KR">Korea, Republic of</option>
      <option value="Kuwait" data-code="KW">Kuwait</option>
      <option value="Kyrgyzstan" data-code="KG">Kyrgyzstan</option>
      <option value="Lao People’s Democratic Republic" data-code="LA"
        >Lao People’s Democratic Republic</option
      > <option value="Latvia" data-code="LV">Latvia</option>
      <option value="Lebanon" data-code="LB">Lebanon</option>
      <option value="Lesotho" data-code="LS">Lesotho</option>
      <option value="Liberia" data-code="LR">Liberia</option>
      <option value="Libya" data-code="LY">Libya</option>
      <option value="Liechtenstein" data-code="LI">Liechtenstein</option>
      <option value="Lithuania" data-code="LT">Lithuania</option>
      <option value="Luxembourg" data-code="LU">Luxembourg</option>
      <option value="Macao" data-code="MO">Macao</option>
      <option value="Madagascar" data-code="MG">Madagascar</option>
      <option value="Malawi" data-code="MW">Malawi</option>
      <option value="Malaysia" data-code="MY">Malaysia</option>
      <option value="Maldives" data-code="MV">Maldives</option>
      <option value="Mali" data-code="ML">Mali</option>
      <option value="Malta" data-code="MT">Malta</option>
      <option value="Marshall Islands" data-code="MH">Marshall Islands</option>
      <option value="Martinique" data-code="MQ">Martinique</option>
      <option value="Mauritania" data-code="MR">Mauritania</option>
      <option value="Mauritius" data-code="MU">Mauritius</option>
      <option value="Mayotte" data-code="YT">Mayotte</option>
      <option value="Mexico" data-code="MX">Mexico</option>
      <option value="Micronesia, Federated States of" data-code="FM"
        >Micronesia, Federated States of</option
      > <option value="Moldova, Republic of" data-code="MD">Moldova, Republic of</option>
      <option value="Monaco" data-code="MC">Monaco</option>
      <option value="Mongolia" data-code="MN">Mongolia</option>
      <option value="Montenegro" data-code="ME">Montenegro</option>
      <option value="Montserrat" data-code="MS">Montserrat</option>
      <option value="Morocco" data-code="MA">Morocco</option>
      <option value="Mozambique" data-code="MZ">Mozambique</option>
      <option value="Myanmar" data-code="MM">Myanmar</option>
      <option value="Namibia" data-code="NA">Namibia</option>
      <option value="Nauru" data-code="NR">Nauru</option>
      <option value="Nepal" data-code="NP">Nepal</option>
      <option value="Netherlands" data-code="NL">Netherlands</option>
      <option value="New Caledonia" data-code="NC">New Caledonia</option>
      <option value="New Zealand" data-code="NZ">New Zealand</option>
      <option value="Nicaragua" data-code="NI">Nicaragua</option>
      <option value="Niger" data-code="NE">Niger</option>
      <option value="Nigeria" data-code="NG">Nigeria</option>
      <option value="Niue" data-code="NU">Niue</option>
      <option value="Norfolk Island" data-code="NF">Norfolk Island</option>
      <option value="North Macedonia" data-code="MK">North Macedonia</option>
      <option value="Northern Mariana Islands" data-code="MP">Northern Mariana Islands</option>
      <option value="Norway" data-code="NO">Norway</option>
      <option value="Oman" data-code="OM">Oman</option>
      <option value="Pakistan" data-code="PK">Pakistan</option>
      <option value="Palau" data-code="PW">Palau</option>
      <option value="Palestine, State of" data-code="PS">Palestine, State of</option>
      <option value="Panama" data-code="PA">Panama</option>
      <option value="Papua New Guinea" data-code="PG">Papua New Guinea</option>
      <option value="Paraguay" data-code="PY">Paraguay</option>
      <option value="Peru" data-code="PE">Peru</option>
      <option value="Philippines" data-code="PH">Philippines</option>
      <option value="Pitcairn" data-code="PN">Pitcairn</option>
      <option value="Poland" data-code="PL">Poland</option>
      <option value="Portugal" data-code="PT">Portugal</option>
      <option value="Puerto Rico" data-code="PR">Puerto Rico</option>
      <option value="Qatar" data-code="QA">Qatar</option>
      <option value="Réunion" data-code="RE">Réunion</option>
      <option value="Romania" data-code="RO">Romania</option>
      <option value="Russian Federation" data-code="RU">Russian Federation</option>
      <option value="Rwanda" data-code="RW">Rwanda</option>
      <option value="Saint Barthélemy" data-code="BL">Saint Barthélemy</option>
      <option value="Saint Helena, Ascension and Tristan da Cunha" data-code="SH"
        >Saint Helena, Ascension and Tristan da Cunha</option
      > <option value="Saint Kitts and Nevis" data-code="KN">Saint Kitts and Nevis</option>
      <option value="Saint Lucia" data-code="LC">Saint Lucia</option>
      <option value="Saint Martin (French part)" data-code="MF">Saint Martin (French part)</option>
      <option value="Saint Pierre and Miquelon" data-code="PM">Saint Pierre and Miquelon</option>
      <option value="Saint Vincent and the Grenadines" data-code="VC"
        >Saint Vincent and the Grenadines</option
      > <option value="Samoa" data-code="WS">Samoa</option>
      <option value="San Marino" data-code="SM">San Marino</option>
      <option value="Sao Tome and Principe" data-code="ST">Sao Tome and Principe</option>
      <option value="Saudi Arabia" data-code="SA">Saudi Arabia</option>
      <option value="Senegal" data-code="SN">Senegal</option>
      <option value="Serbia" data-code="RS">Serbia</option>
      <option value="Seychelles" data-code="SC">Seychelles</option>
      <option value="Sierra Leone" data-code="SL">Sierra Leone</option>
      <option value="Singapore" data-code="SG">Singapore</option>
      <option value="Sint Maarten (Dutch part)" data-code="SX">Sint Maarten (Dutch part)</option>
      <option value="Slovakia" data-code="SK">Slovakia</option>
      <option value="Slovenia" data-code="SI">Slovenia</option>
      <option value="Solomon Islands" data-code="SB">Solomon Islands</option>
      <option value="Somalia" data-code="SO">Somalia</option>
      <option value="South Africa" data-code="ZA">South Africa</option>
      <option value="South Georgia and the South Sandwich Islands" data-code="GS"
        >South Georgia and the South Sandwich Islands</option
      > <option value="South Sudan" data-code="SS">South Sudan</option>
      <option value="Spain" data-code="ES">Spain</option>
      <option value="Sri Lanka" data-code="LK">Sri Lanka</option>
      <option value="Sudan" data-code="SD">Sudan</option>
      <option value="Suriname" data-code="SR">Suriname</option>
      <option value="Svalbard and Jan Mayen" data-code="SJ">Svalbard and Jan Mayen</option>
      <option value="Sweden" data-code="SE">Sweden</option>
      <option value="Switzerland" data-code="CH">Switzerland</option>
      <option value="Syrian Arab Republic" data-code="SY">Syrian Arab Republic</option>
      <option value="Taiwan, Province of China" data-code="TW">Taiwan, Province of China</option>
      <option value="Tajikistan" data-code="TJ">Tajikistan</option>
      <option value="Tanzania, United Republic of" data-code="TZ"
        >Tanzania, United Republic of</option
      > <option value="Thailand" data-code="TH">Thailand</option>
      <option value="Timor-Leste" data-code="TL">Timor-Leste</option>
      <option value="Togo" data-code="TG">Togo</option>
      <option value="Tokelau" data-code="TK">Tokelau</option>
      <option value="Tonga" data-code="TO">Tonga</option>
      <option value="Trinidad and Tobago" data-code="TT">Trinidad and Tobago</option>
      <option value="Tunisia" data-code="TN">Tunisia</option>
      <option value="Turkey" data-code="TR">Turkey</option>
      <option value="Turkmenistan" data-code="TM">Turkmenistan</option>
      <option value="Tuvalu" data-code="TV">Tuvalu</option>
      <option value="Uganda" data-code="UG">Uganda</option>
      <option value="Ukraine" data-code="UA">Ukraine</option>
      <option value="United Arab Emirates" data-code="AE">United Arab Emirates</option>
      <option value="United Kingdom of Great Britain and Northern Ireland" data-code="GB"
        >United Kingdom of Great Britain and Northern Ireland</option
      > <option value="US" data-code="US">United States of America</option>
      <option value="Uruguay" data-code="UY">Uruguay</option>
      <option value="Uzbekistan" data-code="UZ">Uzbekistan</option>
      <option value="Vanuatu" data-code="VU">Vanuatu</option>
      <option value="Venezuela (Bolivarian Republic of)" data-code="VE"
        >Venezuela (Bolivarian Republic of)</option
      > <option value="Viet Nam" data-code="VN">Viet Nam</option>
      <option value="Western Sahara" data-code="EH">Western Sahara</option>
      <option value="Yemen" data-code="YE">Yemen</option>
      <option value="Zambia" data-code="ZM">Zambia</option>
      <option value="Zimbabwe" data-code="ZW">Zimbabwe</option>
    </select>

    {#if formData.providePersonalInfo}
      <div class="personal">
        <div class="horizontal-three">
          {#if formData.country === 'US'}
            <div>
              <InputText required={true} bind:text={formData.zipcode} placeholder="Zipcode" />
            </div>
            <div>
              <InputText
                required={true}
                bind:text={formData.city}
                disabled={true}
                placeholder="City"
              />
            </div>
            <div>
              <InputText
                required={true}
                bind:text={formData.state}
                disabled={true}
                placeholder="State"
              />
            </div>
          {:else}
            <div>
              <InputText required={true} bind:text={formData.zipcode} placeholder="Zipcode" />
            </div>
            <div>
              <InputText required={true} bind:text={formData.city} placeholder="City" />
            </div>
            <div>
              <InputText required={true} bind:text={formData.state} placeholder="State" />
            </div>
          {/if}
        </div>

        <div style="">
          <InputText required={true} bind:text={formData.address} placeholder="Address" />
        </div>
        <div class="horizontal">
          <div>
            <InputText required={true} placeholder="First Name" />
          </div>
          <div>
            <InputText required={true} placeholder="Last Name" />
          </div>
        </div>
        <label for="dob">Date Of Birth</label>
        <input id="dob" type="date" />
        <small>You must be over 18 years old to use this service! </small>
        <div class="mid-break" />
      </div>
    {:else}
      <div class="mid-break" />
    {/if}

    <div class="flex flex-col gap-5">
      <div class="horizontal-check">
        <CheckBox checkBoxLabel="Recieve Email Notifications!" />

        <CheckBox checkBoxLabel="Agree to TOS!" />
      </div>

      <small><u><a href="/tos">Our TOS can be found here</a></u></small>
      <button
        on:click={async (e) => {
          e.preventDefault();

          let result = await callAPIPost('register', loginData);
          if (result == null) {
            return;
          }
          console.log(result);
          setToken(result.body.token);
        }}
        type="submit">Submit</button
      >
    </div>
  </form>
</div>

<style>
  #container {
    padding: 2vw;
    color: var(--TextColor);
    width: 50vw;
    display: flex;
    flex-direction: column;
    background: var(--BackTone0);
  }
  select {
    margin-bottom: 0px;
  }
  form {
    display: flex;
    flex-direction: column;
    gap: 9px;
  }
  .horizontal {
    display: flex;

    gap: 4px;
  }
  .horizontal-check {
    display: flex;
    gap: 4px;
    max-height: 20%;
    height: 2.5rem;
  }
  .horizontal * {
    width: 50%;
  }
  .horizontal-three {
    display: flex;
    gap: 4px;
  }
  .horizontal-three * {
    width: 33%;
  }
  .personal-info-input {
    display: flex;
    gap: 4px;
  }
  input[type='date'] {
    border: 2px solid var(--HighlightTone2);
    background: var(--BackTone1);
    color: var(--TextColor);
  }
  .personal {
    display: flex;
    flex-direction: column;
    gap: 0.3rem;
  }
</style>
