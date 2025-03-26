<script>
  //TODO: STYLE SHEET WORKS UP TO 220%. MAKE 300% COMPLIANT

  import InputBase from './constituent/InputBase.svelte';
  import InputNumber from './constituent/InputNumber.svelte';
  import CheckBox from './constituent/CheckBox.svelte';
  import BTC from '@assets/btc.png';
  import InputTextCriteria from './constituent/InputTextCriteria.svelte';
  import { onMount } from 'svelte';
  import { fly, fade, scale } from 'svelte/transition';
  import zipcodes from 'zipcodes';
  import { callAPIGet, callAPIPost, changePage, setToken } from '@app/lib/consts';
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

  let criteria = [criteriaUserName, criteriaDisplayName, criteriaPassword, emailCriteria];
  let isAllValid = false;
  let passwordConfirm;
  let birthDate = '';
  let is18 = false;
  function birth() {
    let date = new Date(birthDate).getTime() / 1000;
    let now = new Date().getTime() / 1000;
    if (now >= 60 * 60 * 24 * 365 * 18) {
      is18 = true;
    } else {
      is18 = false;
    }
  }
  function allValid(valid) {
    isAllValid = criteria.every((x) => x.valid);
  }
  $: formData.zipcode, allValid(formData.zipcode);
  $: formData.displayName, allValid(loginData.displayName);
  $: formData.password, allValid(loginData.password);
  $: formData.username, allValid(loginData.username);
  $: formData.email, allValid(loginData.email);
  $: birth(birthDate);
</script>

<div id="container">
  <h3 style="margin-top : 0px">Signup With Email</h3>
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
          type="password"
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
    <label for="dob">Date Of Birth</label>
    <input bind:value={birthDate} required id="dob" type="date" />
    <small>You must be over 18 years old to use this service! </small>

    <div class="mid-break" />
    <div class="flex flex-col gap-5">
      {#if isAllValid}
        <button
          on:click={async (e) => {
            e.preventDefault();

            let result = await callAPIPost('register', loginData);
            if (result == null) {
              return;
            }
            console.log(result);
            setToken(result.body.token);
            changePage('/Dashboard');
          }}
          type="submit">Submit</button
        >
      {/if}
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
